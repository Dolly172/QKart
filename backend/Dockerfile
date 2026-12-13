
FROM node:22-alpine

WORKDIR /app

# Copy dependency files first
COPY package*.json ./

# Install production dependencies
RUN npm ci --omit=dev

# Copy backend application code
COPY . .

EXPOSE 8082

CMD ["npm", "start"]
