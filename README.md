# MedTime API (Spring Boot 4 + Hibernate + PostgreSQL)

## Rodar
1. Java 17+ e Maven instalados. Crie o banco: `CREATE DATABASE viverbem;`.
   Copie `.env.example` para `.env` (nesta pasta) e preencha `DB_PASSWORD` (obrigatória) e, se quiser o
   assistente de IA, `GEMINI_API_KEY`. O `.env` não vai para o Git.
   Variáveis definidas no sistema (ex.: `$env:DB_PASSWORD="..."` no PowerShell) têm prioridade sobre o `.env`.
2. (Opcional, para o assistente) crie uma chave gratuita do Google Gemini em aistudio.google.com e coloque em
   `GEMINI_API_KEY`. O modelo padrão é `gemini-3.5-flash-lite` (troque com `GEMINI_MODEL`).
   Sem a chave, `POST /api/assistente/perguntar` responde 503 com uma mensagem amigável.
3. `mvn spring-boot:run`. A API sobe em `http://localhost:8080` e o Hibernate cria as tabelas sozinho (`ddl-auto=update`).
Sem Maven instalado: abra a pasta no IntelliJ ou no VS Code (Extension Pack for Java), ou gere um projeto em start.spring.io para obter o `mvnw` e copie `src/` e `pom.xml` para ele.

## Camadas (MVC)
`model` (entidades JPA) · `repository` (Spring Data) · `service` (regras) · `controller` (REST) · `dto` (JSON) · `config` (CORS, token, erros).

## Modelo de dados (3FN)
usuario(id, nome?, idade?, email único, senha_hash, aceite_lgpd, token, token_expira_em, tentativas_falhas, bloqueado_ate) ·
supervisor(id, usuario_id → usuario, nome, parentesco, online) ·
medicamento(id, usuario_id → usuario, nome, dose, horario, orientacao, ativo) ·
tomada(id, medicamento_id → medicamento, data, tomado_em; único por medicamento+data).
O histórico (dias, sequência e adesão) é calculado a partir de `tomada`, sem dado repetido.

## Ligar o front
No app, `EXPO_PUBLIC_USE_MOCK=false` e `EXPO_PUBLIC_API_URL` apontando para esta API.
Dois ajustes de uma linha no front (a data "de hoje" precisa ir também ao marcar como tomado):
- `src/controllers/MedController.js`: `api.post(\`/api/medicamentos/${id}/tomar?data=${HOJE}\`)`
- `src/services/mock.js`: regex `/^\/api\/medicamentos\/(\d+)\/tomar(\?.*)?$/`

## Publicar no Render (Docker + PostgreSQL)
A pasta tem um `Dockerfile` em duas etapas (compila com Maven/JDK 17 e roda só com o JRE 17). Não precisa de Maven no Render.
1. **Banco:** no Render, *New > PostgreSQL* (plano gratuito). Anote, da *Internal Database URL*
   (`postgresql://USUARIO:SENHA@HOST/BANCO`), o host, o banco, o usuário e a senha.
2. **API:** *New > Web Service*, conecte o repositório do `medtime-back` e escolha **Language: Docker**
   (o Render acha o `Dockerfile` na raiz). Mesma região do banco.
3. **Variáveis de ambiente** (*Environment*), nunca no Git:

   | Variável | Valor |
   |---|---|
   | `DB_HOST` | host da URL interna (ex.: `dpg-xxxx-a`) |
   | `DB_PORT` | `5432` |
   | `DB_NAME` | nome do banco |
   | `DB_USER` / `DB_PASSWORD` | usuário e senha do banco |
   | `DB_PARAMS` | vazio na URL interna; `?sslmode=require` se usar a URL externa |
   | `APP_CORS_ORIGINS` | endereço do site na Netlify, sem barra no fim (ex.: `https://medtime.netlify.app`). Várias origens: separe por vírgula |
   | `GEMINI_API_KEY` | chave do Google Gemini (opcional; sem ela o assistente responde 503 com mensagem amigável) |

   `PORT` não precisa: o Render define sozinho e a API lê em `server.port=${PORT:8080}`.
4. **Primeiro start:** o `spring.jpa.hibernate.ddl-auto=update` cria as tabelas no banco vazio. O endereço da API
   fica como `https://NOME.onrender.com` (use no app: `EXPO_PUBLIC_API_URL`).
5. **Plano gratuito dorme** depois de um tempo sem acesso; o primeiro pedido pode levar cerca de 1 minuto.
   O app espera até 60 s e mostra "Acordando o servidor, só um instante...".

Fuso: o servidor na nuvem roda em UTC, mas o código usa sempre `config/Fuso` (America/Fortaleza) para "hoje" e "agora".

Testar a imagem no PC (com o Postgres local):
```
docker build -t medtime-api .
docker run --rm -p 8080:8080 --env-file .env -e DB_HOST=host.docker.internal medtime-api
```

## Dívida técnica (opcional)
O produto se chama **MedTime**, mas alguns identificadores técnicos mantêm o nome antigo de propósito, para não
quebrar a API nem o banco perto da entrega: o pacote `br.com.viverbem`, a classe `ViverBemApplication`, o
`groupId`/`artifactId` (`viverbem-api`), o `spring.application.name` e o banco `viverbem`.
Renomear depois exige mover os pacotes, criar o banco novo e migrar os dados.
