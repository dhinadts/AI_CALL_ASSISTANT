import { ChatTurnDto } from './chat.dto';

export type ChatRequestLanguage = 'auto' | 'en' | 'ta';

export interface ChatProvider {
  reply(
    messages: ChatTurnDto[],
    language: ChatRequestLanguage,
  ): Promise<string>;
}

export const CHAT_PROVIDER = Symbol('CHAT_PROVIDER');
