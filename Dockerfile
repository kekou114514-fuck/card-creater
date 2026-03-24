FROM ghcr.io/cirruslabs/flutter:stable

WORKDIR /app

ENV PUB_CACHE=/root/.pub-cache

COPY pubspec.yaml ./
RUN flutter pub get

COPY . .

CMD ["bash", "-lc", "flutter pub get && flutter analyze"]
