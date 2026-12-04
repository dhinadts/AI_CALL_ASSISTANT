import { Module } from '@nestjs/common';
import { ChatController } from './chat.controller';
import { CHAT_PROVIDER } from './chat-provider';
import { ChatService } from './chat.service';
import { OpenAiCompatibleChatProvider } from './openai-compatible-chat.provider';

@Module({
  controllers: [ChatController],
  providers: [
    ChatService,
    {
      provide: CHAT_PROVIDER,
      useClass: OpenAiCompatibleChatProvider,
    },
  ],
})
export class ChatModule {}
