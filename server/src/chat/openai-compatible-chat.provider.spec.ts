import {
  BadGatewayException,
  ServiceUnavailableException,
} from '@nestjs/common';
import { ChatRequestDto } from './chat.dto';
import { OpenAiCompatibleChatProvider } from './openai-compatible-chat.provider';
import { ReminderExtractionRequestDto } from '../reminders/reminder-extraction.dto';

describe('OpenAiCompatibleChatProvider', () => {
  const originalEnvironment = { ...process.env };

  beforeEach(() => {
    process.env.AI_API_KEY = 'server-only-test-key';
    process.env.AI_BASE_URL = 'https://provider.example/v1/';
    process.env.AI_MODEL = 'test-model';
  });

  afterEach(() => {
    process.env = { ...originalEnvironment };
    jest.restoreAllMocks();
  });

  it('sends the language instruction and conversation to the configured provider', async () => {
    const fetchMock = jest.spyOn(globalThis, 'fetch').mockResolvedValue(
      new Response(
        JSON.stringify({
          choices: [{ message: { content: 'Hello back.' } }],
        }),
        { status: 200 },
      ),
    );
    const provider = new OpenAiCompatibleChatProvider();
    const messages: ChatRequestDto['messages'] = [
      { role: 'user', content: 'வணக்கம்' },
    ];

    await expect(provider.reply(messages, 'ta')).resolves.toBe('Hello back.');
    expect(fetchMock).toHaveBeenCalledWith(
      'https://provider.example/v1/chat/completions',
      expect.objectContaining({
        headers: expect.objectContaining({
          authorization: 'Bearer server-only-test-key',
        }),
      }),
    );
  });

  it('fails closed when the provider key is missing', async () => {
    delete process.env.AI_API_KEY;
    const fetchMock = jest.spyOn(globalThis, 'fetch');
    const provider = new OpenAiCompatibleChatProvider();

    await expect(
      provider.reply([{ role: 'user', content: 'Hello' }], 'en'),
    ).rejects.toBeInstanceOf(ServiceUnavailableException);
    expect(fetchMock).not.toHaveBeenCalled();
  });

  it('normalizes structured reminder proposals and drops invalid titles', async () => {
    const fetchMock = jest.spyOn(globalThis, 'fetch').mockResolvedValue(
      new Response(
        JSON.stringify({
          choices: [
            {
              message: {
                content: JSON.stringify({
                  proposals: [
                    {
                      title: '  Call Arun  ',
                      dueAt: '2026-12-05T09:00:00+05:30',
                    },
                    { title: 'Send the notes', dueAt: 'not-a-date' },
                    { title: '   ', dueAt: null },
                  ],
                }),
              },
            },
          ],
        }),
        { status: 200 },
      ),
    );
    const provider = new OpenAiCompatibleChatProvider();
    const request: ReminderExtractionRequestDto = {
      text: 'Call Arun on December 5 at 9am and send the notes.',
      language: 'en',
      timeZone: 'Asia/Kolkata',
    };

    await expect(provider.extract(request)).resolves.toEqual([
      { title: 'Call Arun', dueAt: '2026-12-05T03:30:00.000Z' },
      { title: 'Send the notes', dueAt: null },
    ]);
    const requestOptions = fetchMock.mock.calls[0][1] as RequestInit;
    expect(JSON.parse(requestOptions.body as string).response_format).toEqual({
      type: 'json_object',
    });
  });

  it('rejects malformed structured provider output', async () => {
    jest
      .spyOn(globalThis, 'fetch')
      .mockResolvedValue(
        new Response(
          JSON.stringify({ choices: [{ message: { content: 'not json' } }] }),
          { status: 200 },
        ),
      );
    const provider = new OpenAiCompatibleChatProvider();

    await expect(
      provider.extract({ text: 'Call Arun', language: 'auto' }),
    ).rejects.toBeInstanceOf(BadGatewayException);
  });
});
