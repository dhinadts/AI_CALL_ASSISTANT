import {
  ReminderExtractionRequestDto,
  ReminderProposalDto,
} from './reminder-extraction.dto';

export interface ReminderExtractionProvider {
  extract(
    request: ReminderExtractionRequestDto,
  ): Promise<ReminderProposalDto[]>;
}

export const REMINDER_EXTRACTION_PROVIDER = Symbol(
  'REMINDER_EXTRACTION_PROVIDER',
);
