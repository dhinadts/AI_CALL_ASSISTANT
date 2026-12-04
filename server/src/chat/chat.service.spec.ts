import { BadRequestException } from '@nestjs/common';
import { ChatRequestDto } from './chat.dto';
import { ChatService } from './chat.service';

describe('ChatService', () => {
  const provider = {
    reply: jest.fn<
      Promise<string>,
      [ChatRequestDto['messages'], 'auto' | 'en' | 'ta']
    >(),
  };
  let service: ChatService;

  beforeEach(() => {
    provider.reply.mockReset();
    service = new ChatService(provider);
  });

  it('passes validated conversation turns and language to the provider', async () => {
    provider.reply.mockResolvedValue('Vanakkam');
    const request: ChatRequestDto = {
      language: 'ta',
      messages: [{ role: 'user', content: 'வணக்கம்' }],
    };

    await expect(service.reply(request)).resolves.toEqual({
      reply: 'Vanakkam',
    });
    expect(provider.reply).toHaveBeenCalledWith(request.messages, 'ta');
  });

  it('rejects conversations that end with an assistant message', async () => {
    const request: ChatRequestDto = {
      language: 'auto',
      messages: [{ role: 'assistant', content: 'Previous reply' }],
    };

    await expect(service.reply(request)).rejects.toBeInstanceOf(
      BadRequestException,
    );
    expect(provider.reply).not.toHaveBeenCalled();
  });
});
