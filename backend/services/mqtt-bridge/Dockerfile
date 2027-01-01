FROM node:20-alpine

WORKDIR /app
COPY package.json ./
RUN npm install --production
COPY src/ ./src/

EXPOSE 3100

HEALTHCHECK --interval=30s --timeout=5s --start-period=10s \
  CMD wget -qO- http://localhost:3100/health || exit 1

CMD ["node", "src/index.js"]
