import { Inject, Injectable } from '@nestjs/common';
import {
  ReminderExtractionRequestDto,
  ReminderExtractionResponseDto,
} from './reminder-extraction.dto';
import {
  REMINDER_EXTRACTION_PROVIDER,
  type ReminderExtractionProvider,
} from './reminder-extraction.provider';

@Injectable()
export class ReminderExtractionService {
  constructor(
    @Inject(REMINDER_EXTRACTION_PROVIDER)
    private readonly provider: ReminderExtractionProvider,
  ) {}

  async extract(
    request: ReminderExtractionRequestDto,
  ): Promise<ReminderExtractionResponseDto> {
    return { proposals: await this.provider.extract(request) };
  }
}
