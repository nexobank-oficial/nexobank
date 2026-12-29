# Nexo Bank — versão publicável (demonstração)

Site profissional em HTML, CSS e JavaScript puro, pronto para GitHub + Vercel gratuitos.
Nesta versão os dados ficam no `localStorage` do navegador de cada visitante.
É um ambiente de teste: **sem dinheiro real e sem dados pessoais reais**.

## O que funciona

- Landing page branca e responsiva em pt-BR
- Cadastro com validação de CPF, idade mínima de 18 anos e aceite de termos
- Login de cliente e da central pela mesma tela
- Painel do cliente: saldo, pré-aprovado, empréstimo, extrato, notificações, perfil
- Simulação de empréstimo de 1x a 12x (tabela Price)
- Pedido direto até o pré-aprovado; acima dele, proposta para análise, com teto absoluto de R$ 1.500
- Automação desligada: toda proposta aguarda decisão da central
- Saque somente por Pix na chave CPF do próprio cliente
- Guga em chat normal, com respostas locais (sem IA externa) e opção de encerrar
- Painel da central: cadastros, propostas, aprovar/recusar com simulação e senha,
  adicionar saldo com motivo (reembolso, não processamento ou outro), auditoria
- Cliente nunca vê a palavra "gerente"; vê banco, Nexo Bank ou central

## Contas de demonstração

| Perfil | Email | Senha |
|---|---|---|
| Cliente | `cliente@nexobank.com.br` | `Cliente@123` |
| Central | `central@nexobank.com.br` | `Nexo@2027` |

Troque essas senhas antes de qualquer uso além de demonstração.

## Testar no computador

Abra `index.html` no navegador, ou sirva a pasta:

```bash
cd nexo-bank-site
python3 -m http.server 8000
# abra http://localhost:8000
```

Para zerar os dados de teste, limpe os dados do site no navegador
(localStorage das chaves `nexo-bank-site-v1` e `nexo-bank-session-v1`).

## Publicar de graça (GitHub + Vercel)

1. Crie um repositório no GitHub (ex.: `nexobank`) e envie estes arquivos:
   ```bash
   git init
   git add .
   git commit -m "Nexo Bank - primeira versão"
   git branch -M main
   git remote add origin https://github.com/SEU-USUARIO/nexobank.git
   git push -u origin main
   ```
2. Na Vercel, clique em **Add New → Project**, importe o repositório.
3. Framework Preset: **Other**. Não precisa de comando de build.
   Output/public directory: a raiz do projeto (onde está o `index.html`).
4. Clique em **Deploy**. O endereço fica como `nexobank.vercel.app`
   (o nome exato depende da disponibilidade).
5. Cada `git push` novo republica o site automaticamente.

## Supabase (banco de dados de verdade, etapa seguinte)

O projeto Supabase já criado é `https://yjrrqtclotnebhhvoejy.supabase.co`.
Esta versão ainda **não** grava no Supabase; ela usa localStorage para a
demonstração funcionar sem chaves. Para ligar o banco:

1. No painel do Supabase, abra **SQL Editor** e execute `supabase/schema.sql`.
2. Em **Project Settings → API**, copie a **anon public key**.
3. Na Vercel, em **Settings → Environment Variables**, cadastre:
   - `NEXT_PUBLIC_SUPABASE_URL` = `https://yjrrqtclotnebhhvoejy.supabase.co`
   - `NEXT_PUBLIC_SUPABASE_ANON_KEY` = a anon key copiada
4. Nunca coloque a `service_role` key no site nem no GitHub.
5. A próxima etapa de código é trocar o localStorage pelas tabelas do schema,
   usando Supabase Auth para login e as políticas RLS já incluídas.

Veja `.env.example` para o formato das variáveis.

## Limites importantes

- Não é um banco de verdade: operar com dinheiro real exige autorização do
  Banco Central ou uma instituição parceira autorizada.
- Não colete CPF, documentos ou senhas reais de clientes nesta demonstração.
- Senhas no localStorage são apenas para teste local; produção exige
  autenticação no servidor (Supabase Auth) e RLS revisado.

## Identidade visual padrão

- Azul principal: `#0757d8`
- Azul de apoio: `#0a84ff`
- Verde: `#12b76a`
- Fundo: branco (`#ffffff`)
- Texto: `#10233f`

## Tabela de valores padrão

- Juros remuneratórios do empréstimo: **3,99% ao mês**
- IOF pessoa física conforme a lei: **0,38% fixo + 0,0082% ao dia** sobre o
  principal de cada parcela, até 365 dias; calculado, incluído no total e
  exibido no demonstrativo (estimativa com parcelas mensais de 30 dias)
- Tarifas de conta, Pix, cadastro/análise e emissão do contrato: **R$ 0,00**
- Atraso: **multa de 2%** sobre a parcela + **juros de mora de 1% ao mês,
  pro rata**
- Sem outros encargos escondidos
- Toda simulação (landing, empréstimo, proposta e painel da central) usa o
  mesmo cálculo e exibe: valor solicitado, valor liberado líquido, IOF,
  juros, tarifas, parcela, total a pagar e CET mensal/anual
