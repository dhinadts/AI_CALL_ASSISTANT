import { INestApplication, ValidationPipe } from '@nestjs/common';
import { Test, TestingModule } from '@nestjs/testing';
import request from 'supertest';
import { App } from 'supertest/types';
import { AppModule } from '../src/app.module';
import { CHAT_PROVIDER, ChatProvider } from '../src/chat/chat-provider';
import {
  REMINDER_EXTRACTION_PROVIDER,
  ReminderExtractionProvider,
} from '../src/reminders/reminder-extraction.provider';

describe('Chat API (e2e)', () => {
  let app: INestApplication<App>;
  const provider: jest.Mocked<ChatProvider> = {
    reply: jest.fn().mockResolvedValue('Vanakkam!'),
  };
  const extractionProvider: jest.Mocked<ReminderExtractionProvider> = {
    extract: jest.fn().mockResolvedValue([{ title: 'Call Arun', dueAt: null }]),
  };

  beforeEach(async () => {
    provider.reply.mockClear();
    extractionProvider.extract.mockClear();
    const moduleFixture: TestingModule = await Test.createTestingModule({
      imports: [AppModule],
    })
      .overrideProvider(CHAT_PROVIDER)
      .useValue(provider)
      .overrideProvider(REMINDER_EXTRACTION_PROVIDER)
      .useValue(extractionProvider)
      .compile();

    app = moduleFixture.createNestApplication();
    app.setGlobalPrefix('api');
    app.useGlobalPipes(
      new ValidationPipe({
        whitelist: true,
        forbidNonWhitelisted: true,
        transform: true,
      }),
    );
    await app.init();
  });

  it('serves the health check', () => {
    return request(app.getHttpServer())
      .get('/api/health')
      .expect(200)
      .expect({ status: 'ok' });
  });

  it('validates and delegates a bilingual conversation', async () => {
    await request(app.getHttpServer())
      .post('/api/chat')
      .send({
        language: 'ta',
        messages: [{ role: 'user', content: 'வணக்கம்' }],
      })
      .expect(201)
      .expect({ reply: 'Vanakkam!' });

    expect(provider.reply).toHaveBeenCalledWith(
      [{ role: 'user', content: 'வணக்கம்' }],
      'ta',
    );
  });

  it('rejects invalid language and oversized chat payloads', async () => {
    await request(app.getHttpServer())
      .post('/api/chat')
      .send({ language: 'fr', messages: [{ role: 'user', content: 'Hello' }] })
      .expect(400);

    await request(app.getHttpServer())
      .post('/api/chat')
      .send({
        language: 'auto',
        messages: Array.from({ length: 21 }, () => ({
          role: 'user',
          content: 'Hello',
        })),
      })
      .expect(400);
  });

  it('returns reminder proposals from user-provided transcript text', async () => {
    await request(app.getHttpServer())
      .post('/api/reminders/extract')
      .send({
        text: 'Please call Arun about the proposal tomorrow.',
        language: 'en',
        timeZone: 'Asia/Kolkata',
      })
      .expect(201)
      .expect({
        proposals: [{ title: 'Call Arun', dueAt: null }],
      });

    expect(extractionProvider.extract).toHaveBeenCalledWith({
      text: 'Please call Arun about the proposal tomorrow.',
      language: 'en',
      timeZone: 'Asia/Kolkata',
    });
  });

  it('rejects empty transcript text', async () => {
    await request(app.getHttpServer())
      .post('/api/reminders/extract')
      .send({ text: '', language: 'auto' })
      .expect(400);
  });

  afterEach(async () => {
    await app.close();
  });
});
