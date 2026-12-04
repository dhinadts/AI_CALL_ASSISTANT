import {
  IsIn,
  IsOptional,
  IsString,
  MaxLength,
  MinLength,
} from 'class-validator';

export class ReminderExtractionRequestDto {
  @IsString()
  @MinLength(3)
  @MaxLength(12000)
  text!: string;

  @IsIn(['auto', 'en', 'ta'])
  language!: 'auto' | 'en' | 'ta';

  @IsOptional()
  @IsString()
  @MaxLength(100)
  timeZone?: string;
}

export interface ReminderProposalDto {
  title: string;
  dueAt: string | null;
}

export interface ReminderExtractionResponseDto {
  proposals: ReminderProposalDto[];
}
