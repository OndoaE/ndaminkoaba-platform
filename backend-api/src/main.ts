import { ValidationPipe } from '@nestjs/common';
import { NestFactory } from '@nestjs/core';
import type { NestExpressApplication } from '@nestjs/platform-express';
import { SwaggerModule, DocumentBuilder } from '@nestjs/swagger';
import { json, urlencoded } from 'express';
import helmet from 'helmet';
import morgan from 'morgan';

import { AppModule } from './app.module';
import { HttpExceptionFilter } from './common/filters/http-exception.filter';
import { ResponseInterceptor } from './common/interceptors/response.interceptor';
import { PublishedLessonsInterceptor } from './common/lesson-visibility/published-lessons.interceptor';
import { publishedOnlyEnabled } from './common/lesson-visibility/lesson-visibility';

async function bootstrap() {
  const app = await NestFactory.create<NestExpressApplication>(AppModule);

  // `req.ip` honours X-Forwarded-For only up to this many proxy hops. It is
  // NOT what the rate limiter uses: Railway's path has a variable number of
  // hops, so the limiter reads the client address from X-Real-IP instead (see
  // common/throttler/client-ip.ts). Kept at one hop for anything else that
  // reads req.ip; set TRUST_PROXY to change it, 0 disables it.
  app.set('trust proxy', Number(process.env.TRUST_PROXY ?? 1));

  // Unauthenticated credential routes only ever carry a few short fields, so
  // they get a tiny body limit instead of the 25mb one below. This parser is
  // registered first, so it handles these requests before the global one.
  app.use('/api/auth', json({ limit: '100kb' }));

  // Express's default JSON body limit (100kb) is far too small for a
  // whole-book USFM import (Ewondo + English text for every verse of a
  // book easily exceeds that) — raised so /bible-verses/bulk and similar
  // bulk-content endpoints don't 500 on large-but-legitimate payloads.
  app.use(json({ limit: '25mb' }));
  app.use(urlencoded({ limit: '25mb', extended: true }));

  // The QR code on every certificate PDF encodes /api/certificates/verify/<code>,
  // which answers with JSON. A person scanning it with a phone camera arrives in a
  // browser, so browsers (Accept: text/html) are sent to the readable verification
  // page of the web app; the app and other API clients keep getting JSON.
  const webAppUrl = (process.env.WEB_APP_URL || 'https://app.ndaminkoaba.com').replace(/\/$/, '');
  app.use('/api/certificates/verify', (req, res, next) => {
    if (req.method !== 'GET' || req.accepts(['json', 'html']) !== 'html') return next();
    const code = req.path.replace(/^\/+|\/+$/g, '');
    if (!code || code.includes('/')) return next();
    res.redirect(302, `${webAppUrl}/verify/${encodeURIComponent(code)}`);
  });

  // Exposed so browser-side PDF/EPUB viewers (which read these headers via
  // JS to drive ranged/partial fetches) can see them on cross-origin
  // /uploads responses — the CORS-safelisted header set doesn't include
  // Content-Range or Accept-Ranges by default.
  //
  // CORS_ORIGINS is a comma-separated allowlist (e.g. the deployed web app's
  // origin) for production; left unset, all origins are allowed, which is
  // fine for local development and short-lived tunnel-based testing but
  // should be set before this is a long-lived public deployment.
  const corsOrigins = process.env.CORS_ORIGINS?.split(',')
    .map((o) => o.trim())
    .filter(Boolean);
  app.enableCors({
    origin: corsOrigins && corsOrigins.length > 0 ? corsOrigins : true,
    exposedHeaders: ['Content-Range', 'Accept-Ranges', 'Content-Length'],
  });
  // Default Helmet policy is same-origin, which silently blocks the web
  // build's <audio>/<img> tags from loading /uploads files as plain media
  // resources whenever the Flutter web app and the API are on different
  // origins (always true here — separate ports in dev, separate domains
  // over the tunnels used for testing). CORS above already governs which
  // origins may read these responses, so this header is redundant with (and
  // stricter than) that policy — cross-origin is the correct setting for an
  // API that's meant to be consumed from a separate frontend origin.
  app.use(helmet({ crossOriginResourcePolicy: { policy: 'cross-origin' } }));
  app.use(morgan('dev'));

  app.setGlobalPrefix('api');

  app.useGlobalPipes(
    new ValidationPipe({
      whitelist: true,
      transform: true,
      forbidNonWhitelisted: true,
    }),
  );

  app.useGlobalFilters(new HttpExceptionFilter());
  // The second one runs closer to the route, so it filters the plain result
  // before it is wrapped. It does nothing unless LESSONS_PUBLISHED_ONLY=true.
  app.useGlobalInterceptors(
    new ResponseInterceptor(),
    new PublishedLessonsInterceptor(),
  );

  // Swagger UI publishes a full map of the API, so it is off in production
  // unless explicitly enabled (SWAGGER_ENABLED=true); on by default elsewhere.
  const swaggerEnabled = process.env.SWAGGER_ENABLED
    ? process.env.SWAGGER_ENABLED === 'true'
    : process.env.NODE_ENV !== 'production';

  if (swaggerEnabled) {
    const config = new DocumentBuilder()
      .setTitle('NdaMinkoaba API')
      .setDescription('AI-assisted indigenous language learning platform API')
      .setVersion('1.0')
      .addBearerAuth(
        {
          type: 'http',
          scheme: 'bearer',
          bearerFormat: 'JWT',
          name: 'Authorization',
          in: 'header',
        },
        'access-token',
      )
      .build();

    const document = SwaggerModule.createDocument(app, config);
    SwaggerModule.setup('api/docs', app, document);
  }

  const port = process.env.PORT ?? 3000;
  await app.listen(port);

  console.log(`NdaMinkoaba API running on http://localhost:${port}`);
  console.log(
    `Published lessons only: ${publishedOnlyEnabled() ? 'ON' : 'off'}`,
  );
}

bootstrap();