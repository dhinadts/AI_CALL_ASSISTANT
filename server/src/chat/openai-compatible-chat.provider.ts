import {
  HttpException,
  HttpStatus,
  BadGatewayException,
  Injectable,
  ServiceUnavailableException,
} from '@nestjs/common';
import type { ChatTurnDto } from './chat.dto';
import type { ChatProvider, ChatRequestLanguage } from './chat-provider';
import type { ReminderExtractionProvider } from '../reminders/reminder-extraction.provider';
import type {
  ReminderExtractionRequestDto,
  ReminderProposalDto,
} from '../reminders/reminder-extraction.dto';

interface ChatCompletionResponse {
  choices?: Array<{
    message?: {
      content?: string | null;
    };
  }>;
}

@Injectable()
export class OpenAiCompatibleChatProvider
  implements ChatProvider, ReminderExtractionProvider
{
  async reply(
    messages: ChatTurnDto[],
    language: ChatRequestLanguage,
  ): Promise<string> {
    const apiKey = process.env.AI_API_KEY;
    const baseUrl = process.env.AI_BASE_URL;
    const model = process.env.AI_MODEL;
    if (!apiKey || !baseUrl || !model) {
      throw new ServiceUnavailableException(
        'The AI chat provider is not configured.',
      );
    }

    let response: Response;
    try {
      response = await fetch(
        `${baseUrl.replace(/\/+$/, '')}/chat/completions`,
        {
          method: 'POST',
          headers: {
            authorization: `Bearer ${apiKey}`,
            'content-type': 'application/json',
          },
          body: JSON.stringify({
            model,
            temperature: 0.6,
            max_tokens: 700,
            messages: [
              { role: 'system', content: this.systemPrompt(language) },
              ...messages.map(({ role, content }) => ({ role, content })),
            ],
          }),
          signal: AbortSignal.timeout(25_000),
        },
      );
    } catch {
      throw new ServiceUnavailableException(
        'The AI provider could not be reached.',
      );
    }

    if (response.status === 429) {
      throw new HttpException(
        'The AI provider is rate limited.',
        HttpStatus.TOO_MANY_REQUESTS,
      );
    }
    if (!response.ok) {
      throw new ServiceUnavailableException(
        'The AI provider could not complete this request.',
      );
    }

    const payload = (await response.json()) as ChatCompletionResponse;
    const reply = payload.choices?.[0]?.message?.content?.trim();
    if (!reply) {
      throw new ServiceUnavailableException(
        'The AI provider returned an empty response.',
      );
    }
    return reply;
  }

  async extract(
    request: ReminderExtractionRequestDto,
  ): Promise<ReminderProposalDto[]> {
    const languageInstruction = {
      auto: 'Preserve the language of each task, supporting Tamil and English.',
      en: 'Return reminder titles in English.',
      ta: 'Return reminder titles in Tamil.',
    }[request.language];
    const timeZone = request.timeZone ?? 'UTC';

    const payload = await this.createCompletion({
      temperature: 0.1,
      maxTokens: 900,
      responseFormat: { type: 'json_object' },
      messages: [
        {
          role: 'system',
          content: [
            'Extract only explicit, actionable follow-up tasks from the provided user text.',
            'Never invent tasks or claim this text is a phone-call recording.',
            languageInstruction,
            `Return JSON only with shape {"proposals":[{"title":"...","dueAt":null}]}.`,
            'Include at most 10 proposals. Use dueAt as an ISO-8601 timestamp with the correct UTC offset for the supplied IANA timezone; use null when the text gives no clear due date or time.',
            `IANA timezone: ${timeZone}.`,
          ].join(' '),
        },
        { role: 'user', content: request.text },
      ],
    });

    const content = payload.choices?.[0]?.message?.content?.trim();
    if (!content) {
      throw new ServiceUnavailableException(
        'The AI provider returned an empty extraction response.',
      );
    }

    let decoded: unknown;
    try {
      decoded = JSON.parse(content);
    } catch {
      throw new BadGatewayException(
        'The AI provider returned invalid reminder data.',
      );
    }
    if (
      typeof decoded !== 'object' ||
      decoded === null ||
      !('proposals' in decoded) ||
      !Array.isArray(decoded.proposals)
    ) {
      throw new BadGatewayException(
        'The AI provider returned invalid reminder data.',
      );
    }

    return decoded.proposals.slice(0, 10).flatMap((proposal) => {
      if (
        typeof proposal !== 'object' ||
        proposal === null ||
        !('title' in proposal) ||
        typeof proposal.title !== 'string'
      ) {
        return [];
      }

      const title = proposal.title.trim().slice(0, 200);
      if (!title) return [];

      const dueAt =
        'dueAt' in proposal && typeof proposal.dueAt === 'string'
          ? this.validIsoDate(proposal.dueAt)
          : null;
      return [{ title, dueAt }];
    });
  }

  private async createCompletion(request: {
    messages: Array<{ role: 'system' | 'user' | 'assistant'; content: string }>;
    temperature: number;
    maxTokens: number;
    responseFormat?: { type: 'json_object' };
  }): Promise<ChatCompletionResponse> {
    const apiKey = process.env.AI_API_KEY;
    const baseUrl = process.env.AI_BASE_URL;
    const model = process.env.AI_MODEL;
    if (!apiKey || !baseUrl || !model) {
      throw new ServiceUnavailableException(
        'The AI provider is not configured.',
      );
    }

    let response: Response;
    try {
      response = await fetch(
        `${baseUrl.replace(/\/+$/, '')}/chat/completions`,
        {
          method: 'POST',
          headers: {
            authorization: `Bearer ${apiKey}`,
            'content-type': 'application/json',
          },
          body: JSON.stringify({
            model,
            temperature: request.temperature,
            max_tokens: request.maxTokens,
            ...(request.responseFormat
              ? { response_format: request.responseFormat }
              : {}),
            messages: request.messages,
          }),
          signal: AbortSignal.timeout(25_000),
        },
      );
    } catch {
      throw new ServiceUnavailableException(
        'The AI provider could not be reached.',
      );
    }

    if (response.status === 429) {
      throw new HttpException(
        'The AI provider is rate limited.',
        HttpStatus.TOO_MANY_REQUESTS,
      );
    }
    if (!response.ok) {
      throw new ServiceUnavailableException(
        'The AI provider could not complete this request.',
      );
    }
    return (await response.json()) as ChatCompletionResponse;
  }

  private validIsoDate(value: string): string | null {
    if (!/(Z|[+-]\d{2}:\d{2})$/i.test(value)) return null;
    const timestamp = Date.parse(value);
    return Number.isNaN(timestamp) ? null : new Date(timestamp).toISOString();
  }

  private systemPrompt(language: ChatRequestLanguage): string {
    const languageInstruction = {
      auto: 'Reply in the language used by the user, supporting both Tamil and English.',
      en: 'Reply in English.',
      ta: 'Reply in Tamil.',
    }[language];

    return [
      'You are DHINADTS AI Call Assistant, a concise and helpful conversation assistant.',
      languageInstruction,
      'Do not claim to have listened to or recorded a phone call unless its transcript is explicitly provided in the conversation.',
    ].join(' ');
  }
}
