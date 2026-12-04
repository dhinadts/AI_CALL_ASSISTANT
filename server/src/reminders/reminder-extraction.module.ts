import { Module } from '@nestjs/common';
import { OpenAiCompatibleChatProvider } from '../chat/openai-compatible-chat.provider';
import { ReminderExtractionController } from './reminder-extraction.controller';
import { REMINDER_EXTRACTION_PROVIDER } from './reminder-extraction.provider';
import { ReminderExtractionService } from './reminder-extraction.service';

@Module({
  controllers: [ReminderExtractionController],
  providers: [
    ReminderExtractionService,
    OpenAiCompatibleChatProvider,
    {
      provide: REMINDER_EXTRACTION_PROVIDER,
      useExisting: OpenAiCompatibleChatProvider,
    },
  ],
})
export class ReminderExtractionModule {}
