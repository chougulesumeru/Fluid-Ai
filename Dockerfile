FROM nodejs:18-alpine 

WORKDIR /app 

COPY package*.json ./

RUN npm install --production 

# copy the actual code 
COPY app.js .

EXPOSE 3000

USER node

CMD ["node", "app.js"] 

