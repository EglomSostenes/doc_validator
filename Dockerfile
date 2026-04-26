FROM ruby:3.4.2-slim

# Dependências do sistema
RUN apt-get update -qq && apt-get install -y wget gnupg lsb-release && \
    echo "deb http://apt.postgresql.org/pub/repos/apt $(lsb_release -cs)-pgdg main" > /etc/apt/sources.list.d/pgdg.list && \
    wget --quiet -O - https://www.postgresql.org/media/keys/ACCC4CF8.asc | apt-key add - && \
    apt-get update -qq && \
    apt-get install -y \
      postgresql-client-16 \
      build-essential \
      libpq-dev \
      curl \
      git \
      libvips-dev \
      libjpeg-dev \
      libpng-dev \
      libwebp-dev \
      libyaml-dev \
    && rm -rf /var/lib/apt/lists/*

WORKDIR /app

# Gems
COPY Gemfile Gemfile.lock ./
RUN bundle install --jobs 4 --retry 3

# Código da aplicação
COPY . .

# Assets (produção)
ARG RAILS_ENV=development
ENV RAILS_ENV=${RAILS_ENV}

RUN if [ "$RAILS_ENV" = "production" ]; then \
  SECRET_KEY_BASE_DUMMY=1 bundle exec rails assets:precompile; \
fi

EXPOSE 3000

ENTRYPOINT ["./bin/docker-entrypoint.sh"]
CMD ["bundle", "exec", "rails", "server", "-b", "0.0.0.0"]
