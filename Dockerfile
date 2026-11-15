# Etapa 1: compila o Flutter Web
FROM ghcr.io/cirruslabs/flutter:stable AS build
WORKDIR /app
COPY pubspec.yaml pubspec.lock ./
RUN flutter pub get
COPY . .
RUN flutter build web --release

# Etapa 2: serve os arquivos estáticos com nginx
# O entrypoint oficial do nginx faz envsubst dos templates em
# /etc/nginx/templates/*.template usando as variáveis de ambiente
# (o Railway injeta $PORT automaticamente).
FROM nginx:alpine
RUN rm -f /etc/nginx/conf.d/default.conf
COPY nginx.conf /etc/nginx/templates/default.conf.template
COPY --from=build /app/build/web /usr/share/nginx/html
