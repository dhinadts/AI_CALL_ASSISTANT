import { Body, Controller, Post } from '@nestjs/common';
import { ReminderExtractionRequestDto } from './reminder-extraction.dto';
import { ReminderExtractionService } from './reminder-extraction.service';

@Controller('reminders')
export class ReminderExtractionController {
  constructor(private readonly extraction: ReminderExtractionService) {}

  @Post('extract')
  extract(@Body() request: ReminderExtractionRequestDto) {
    return this.extraction.extract(request);
  }
}
