import { BadRequestException, Inject, Injectable } from '@nestjs/common';
import { ChatReplyDto, ChatRequestDto } from './chat.dto';
import { CHAT_PROVIDER, type ChatProvider } from './chat-provider';

@Injectable()
export class ChatService {
  constructor(@Inject(CHAT_PROVIDER) private readonly provider: ChatProvider) {}

  async reply(request: ChatRequestDto): Promise<ChatReplyDto> {
    const latestMessage = request.messages.at(-1);
    if (!latestMessage || latestMessage.role !== 'user') {
      throw new BadRequestException('The last message must be from the user.');
    }

    const reply = await this.provider.reply(request.messages, request.language);
    return { reply };
  }
}
