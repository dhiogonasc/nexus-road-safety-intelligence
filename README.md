# Nexus Road Safety Intelligence

Projeto de engenharia e análise de dados de ocorrências de trânsito. A solução utiliza dbt para transformar os arquivos CSV de origem em modelos analíticos organizados em camadas e PostgreSQL para armazenar os dados tratados.

## Visão geral

O projeto implementa um fluxo de transformação com três camadas:

- **Staging:** leitura, padronização e validação inicial dos registros de ocorrências.
- **Core:** construção de dimensões de categoria, clima, local e tempo, além da tabela fato de ocorrências.
- **Analytics:** consolidação dos dados em uma visão geral para consultas e exploração analítica.

O projeto também disponibiliza Metabase para exploração dos dados e pgAdmin para administração dos bancos PostgreSQL.

## Tecnologias

- Python 3.11
- dbt Core
- dbt-duckdb
- PostgreSQL 16
- Docker e Docker Compose
- Metabase
- pgAdmin

## Estrutura do projeto

```text
.
├── README.md
├── requirements.txt
└── src/
    ├── dbt_project.yml
    ├── profiles.yml
    ├── docker-compose.yml
    ├── .env.example
    ├── analyses/
    ├── data/
    │   └── raw/
    │       └── acidentes/
    ├── macros/
    │   ├── common/
    │   └── utils/
    ├── models/
    │   ├── staging/
    │   ├── core/
    │   │   ├── dimension/
    │   │   └── fact/
    │   └── analytics/
    ├── seeds/
    ├── snapshots/
    └── tests/
```

## Pré-requisitos

Para executar com Docker:

- Docker Engine ou Docker Desktop
- Docker Compose v2

Para executar localmente:

- Python 3.11
- pip
- Acesso a instâncias PostgreSQL compatíveis com a configuração do projeto

## Dados de entrada

O modelo de staging lê arquivos CSV a partir do caminho configurado em `src/dbt_project.yml`:

```text
data/raw/acidentes/*.csv
```

Como o caminho é relativo ao diretório do projeto dbt (`src`), coloque os arquivos de entrada em:

```text
src/data/raw/acidentes/
```

Os arquivos devem conter cabeçalho e utilizar `;` como delimitador. A leitura está configurada com codificação `ISO-8859-1`, inferência desabilitada para os campos (`all_varchar=true`) e união de colunas por nome.

Entre os campos utilizados pelo modelo estão `id`, `uf`, `classificacao_acidente`, `condicao_metereologica`, `br`, `uso_solo`, `data_inversa`, `pessoas` e `mortos`.

O repositório disponibiliza `src/seeds/base_malha_geografica.csv`, utilizado para enriquecer os dados com região e nome da unidade federativa.

> Os arquivos CSV brutos não estão incluídos na estrutura disponibilizada. É necessário adicioná-los ao diretório indicado antes de executar as transformações.

## Execução com Docker Compose

Os comandos desta seção devem ser executados a partir do diretório `src`.

### 1. Subir os bancos de dados

```bash
cd src
docker compose up -d rsi-db-core rsi-db-analytics
```

O Compose inicia dois serviços PostgreSQL:

| Serviço | Banco | Porta no host |
|---|---|---:|
| `rsi-db-core` | `rsi-core` | `5432` |
| `rsi-db-analytics` | `rsi-analytics` | `5433` |

Aguarde os healthchecks dos serviços ficarem saudáveis.

### 2. Executar as transformações dbt

Com os arquivos CSV já posicionados em `src/data/raw/acidentes/`, execute:

```bash
docker compose run --rm rsi-dbt-build
```

O serviço instala `dbt-duckdb` no container e executa `dbt build`. O comando constrói os seeds, modelos e testes definidos no projeto.

### 3. Subir as ferramentas de administração e análise

```bash
docker compose up -d rsi-db-metabase rsi-app-metabase rsi-app-pgadmin
```

Acessos locais configurados no Compose:

| Ferramenta | Endereço |
|---|---|
| Metabase | http://localhost:3000 |
| pgAdmin | http://localhost:5050 |

Credenciais iniciais configuradas no arquivo `docker-compose.yml`:

- **pgAdmin:** `nexus@rsi.com`
- **Senha do pgAdmin:** `nexusrsi`

As credenciais dos bancos também estão declaradas no Compose. Elas são valores de desenvolvimento e devem ser alteradas antes de qualquer implantação compartilhada ou de produção.

### 4. Encerrar os serviços

```bash
docker compose down
```

Para remover também os volumes persistentes dos bancos (isso apaga os dados armazenados):

```bash
docker compose down -v
```

## Execução local

A execução local utiliza o perfil `dev` definido em `src/profiles.yml`. Esse perfil usa DuckDB como ambiente de execução dbt e anexa os bancos PostgreSQL de Core e Analytics.

### 1. Criar e ativar um ambiente virtual

Na raiz do repositório:

```bash
python -m venv .venv
```

Linux/macOS:

```bash
source .venv/bin/activate
```

Windows PowerShell:

```powershell
.venv\Scripts\Activate.ps1
```

### 2. Instalar as dependências

```bash
pip install -r requirements.txt
```

### 3. Iniciar os bancos PostgreSQL

Com Docker Compose, a partir de `src`:

```bash
docker compose up -d rsi-db-core rsi-db-analytics
```

Ao executar o dbt fora do Docker, os serviços PostgreSQL devem estar acessíveis em `localhost`, nas portas `5432` e `5433`, conforme os valores padrão do perfil `dev`.

### 4. Executar o dbt

```bash
cd src
dbt debug
dbt build
```

O comando `dbt debug` verifica a configuração e a conexão. `dbt build` executa seeds, modelos e testes.

## Comandos dbt úteis

Execute os comandos dentro de `src`:

```bash
# Validar perfil e conexões
dbt debug

# Executar seeds
dbt seed

# Executar modelos
dbt run

# Executar testes
dbt test

# Executar seeds, modelos e testes na ordem apropriada
dbt build

# Remover artefatos gerados
dbt clean

# Gerar documentação
dbt docs generate

# Iniciar servidor local da documentação
dbt docs serve
```

## Modelagem de dados

### Staging

`stg_ocorrencias` realiza a leitura dos CSVs, normaliza campos textuais, converte datas e valores numéricos, padroniza informações de clima, rodovia e tipo de área, remove registros sem campos essenciais e mantém um registro por identificador de ocorrência.

### Core

As dimensões são:

- `dim_categoria`: classificação do acidente.
- `dim_clima`: condição meteorológica.
- `dim_local`: região, unidade federativa, tipo de área e rodovia.
- `dim_tempo`: data, ano, mês, semana e dia da semana.

A tabela fato é `fct_ocorrencia`, que relaciona as dimensões por chaves substitutas e armazena os totais de envolvidos e mortos.

### Analytics

O modelo `overview` reúne atributos das dimensões e métricas da tabela fato em uma estrutura destinada à análise.

## Configuração

As configurações centrais estão em:

- `src/dbt_project.yml`: caminhos, variáveis e materializações dos modelos.
- `src/profiles.yml`: perfis de conexão dbt (`dev` e `prod`).
- `src/docker-compose.yml`: serviços, portas, volumes e variáveis dos containers.
- `src/.env.example`: exemplo de variáveis de ambiente.

O perfil `dev` utiliza variáveis `DBT_*` para configurar as conexões PostgreSQL. Os valores padrão correspondem ao ambiente local definido no Compose. Se alterar usuários, senhas, hosts ou portas, atualize as variáveis correspondentes antes de executar o dbt.

O perfil `prod` possui variáveis de conexão próprias (`DB_USER`, `DB_PASSWORD`, `DB_HOST`, `DB_PORT` e outras). Configure-as no ambiente de execução antes de selecionar esse perfil. O arquivo `.env.example` não configura automaticamente as variáveis do shell nem é carregado automaticamente pelo dbt.

## Testes e qualidade

Os arquivos `schema.yml` definem contratos e testes para os modelos, incluindo:

- unicidade e obrigatoriedade de identificadores;
- integridade referencial entre fatos e dimensões;
- valores aceitos para regiões, unidades federativas, meses, dias da semana e tipos de área.

Execute os testes com:

```bash
cd src
dbt test
```

Ou execute o fluxo completo com `dbt build`.

## Observações

- Os caminhos de dados são relativos ao diretório `src`, onde está o `dbt_project.yml`.
- A execução depende da presença dos CSVs de origem no diretório esperado.
- Os serviços, portas e credenciais documentados refletem a configuração atual de `src/docker-compose.yml`; ajuste-os conforme o ambiente.
- Não utilize as credenciais padrão do Compose em ambientes de produção.
