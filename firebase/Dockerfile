FROM node:24.24.0-alpine
RUN npm install --global --no-audit firebase-tools@15.39.0 && mkdir -p /home/node/accounts /app && chown node:node /home/node/accounts /app
WORKDIR /app
COPY firebase.json .
USER node
CMD ["firebase", "emulators:start", "--project", "demo-pradox", "--only", "auth"]
