# 🏗️ Primeira Stack com AWS CloudFormation

> Laboratório prático do bootcamp DIO — implementação de infraestrutura como código com AWS CloudFormation.

---

## 📋 Índice

- [Sobre o Projeto](#sobre-o-projeto)
- [Conceitos Aprendidos](#conceitos-aprendidos)
- [Estrutura da Stack](#estrutura-da-stack)
- [Passo a Passo da Implementação](#passo-a-passo-da-implementação)
- [Template CloudFormation](#template-cloudformation)
- [Erros Encontrados e Soluções](#erros-encontrados-e-soluções)
- [Insights e Boas Práticas](#insights-e-boas-práticas)
- [Referências](#referências)

---

## Sobre o Projeto

Este repositório documenta a implementação da primeira Stack com AWS CloudFormation, realizada como parte do laboratório prático da DIO. O objetivo foi provisionar recursos AWS de forma declarativa, utilizando um arquivo YAML como única fonte de verdade da infraestrutura.

**Recursos provisionados:**
- Bucket S3 com versionamento habilitado
- Security Group para EC2
- Instância EC2 (Amazon Linux 2, t2.micro)

---

## Conceitos Aprendidos

### Infrastructure as Code (IaC)

IaC é a prática de gerenciar e provisionar infraestrutura através de arquivos de configuração, em vez de processos manuais. Os principais benefícios são:

| Benefício | Descrição |
|---|---|
| **Reprodutibilidade** | O mesmo template gera infraestrutura idêntica em qualquer conta/região |
| **Versionamento** | O estado da infraestrutura fica no Git, junto ao código da aplicação |
| **Automação** | Deploy via pipeline CI/CD sem intervenção manual |
| **Auditoria** | Histórico completo de quem mudou o quê e quando |

### CloudFormation: Principais Componentes

```
Template (.yaml ou .json)
├── AWSTemplateFormatVersion  → versão do schema (sempre "2010-09-09")
├── Description               → descrição legível da stack
├── Parameters                → variáveis de entrada (ex: ambiente, tipo de instância)
├── Resources                 → recursos AWS a serem criados (obrigatório)
├── Outputs                   → valores exportados após criação (ex: ARNs, IPs)
├── Mappings                  → tabelas de lookup estáticas
└── Conditions                → lógica condicional (ex: criar recurso só em prod)
```

### Ciclo de Vida de uma Stack

```
Criação         → Status: CREATE_IN_PROGRESS → CREATE_COMPLETE
Atualização     → Status: UPDATE_IN_PROGRESS → UPDATE_COMPLETE
Falha           → Status: ROLLBACK_IN_PROGRESS → ROLLBACK_COMPLETE
Deleção         → Status: DELETE_IN_PROGRESS → DELETE_COMPLETE
```

O CloudFormation gerencia dependências automaticamente. Se o recurso A referencia o recurso B, B é criado primeiro.

### Funções Intrínsecas

Funções especiais que permitem lógica dentro do template:

| Função | Uso | Exemplo |
|---|---|---|
| `!Ref` | Referencia o valor de um recurso ou parâmetro | `!Ref NomeAmbiente` |
| `!Sub` | Interpolação de string com variáveis | `!Sub "bucket-${AWS::AccountId}"` |
| `!GetAtt` | Obtém atributo de um recurso criado | `!GetAtt Instancia.PublicIp` |
| `!Join` | Concatena uma lista de valores | `!Join ["-", [a, b, c]]` |
| `!Select` | Seleciona item de lista por índice | `!Select [0, !GetAZs ""]` |
| `!If` | Condicional ternário | `!If [IsProd, t3.large, t2.micro]` |

### Pseudo-Parâmetros

Variáveis automáticas da AWS, sem necessidade de declaração:

- `AWS::AccountId` — ID da conta AWS
- `AWS::Region` — região atual (ex: `us-east-1`)
- `AWS::StackName` — nome da stack atual
- `AWS::NoValue` — remove um atributo condicionalmente

---

## Estrutura da Stack

```
┌─────────────────────────────────────────┐
│           AWS CloudFormation            │
│                                         │
│  ┌─────────────────────────────────┐    │
│  │         Stack: dio-lab          │    │
│  │                                 │    │
│  │  ┌──────────┐  ┌─────────────┐  │    │
│  │  │ S3 Bucket│  │  EC2 + SG   │  │    │
│  │  │(versionado)│  │ (t2.micro) │  │    │
│  │  └──────────┘  └─────────────┘  │    │
│  └─────────────────────────────────┘    │
└─────────────────────────────────────────┘
```

---

## Passo a Passo da Implementação

### 1. Acessar o Console AWS

Navegar para **CloudFormation** no console AWS (buscar "CloudFormation" na barra de pesquisa).

### 2. Criar Nova Stack

- Clicar em **"Create stack"** → **"With new resources (standard)"**
- Selecionar **"Upload a template file"**
- Fazer upload do arquivo `templates/primeira-stack.yaml`
- Clicar em **"Next"**

### 3. Configurar Parâmetros

Preencher os parâmetros solicitados:

| Parâmetro | Valor usado | Descrição |
|---|---|---|
| `Stack name` | `dio-lab-cloudformation` | Nome identificador da stack |
| `NomeAmbiente` | `dev` | Ambiente de deploy |
| `TipoInstancia` | `t2.micro` | Tipo da EC2 (free tier) |

### 4. Revisar e Confirmar

- Na tela de revisão, verificar o **Change Set Preview**
- Marcar o checkbox de IAM (se aplicável)
- Clicar em **"Submit"**

### 5. Acompanhar a Criação

Na aba **"Events"** da stack, é possível acompanhar cada recurso sendo criado em tempo real. A ordem de criação respeitará as dependências implícitas do template.

### 6. Verificar Outputs

Após `CREATE_COMPLETE`, acessar a aba **"Outputs"** para ver o nome do bucket, ID da instância e IP público.

### 7. Limpar os Recursos

> ⚠️ **Importante:** deletar a stack ao final para evitar cobranças!

Selecionar a stack → **"Delete"** → confirmar. O CloudFormation remove todos os recursos provisionados.

---

## Template CloudFormation

O template completo está em [`templates/primeira-stack.yaml`](templates/primeira-stack.yaml).

**Destaques do template:**

```yaml
# Uso de !Sub para nomes únicos por conta/ambiente
BucketName: !Sub "dio-lab-${NomeAmbiente}-${AWS::AccountId}"

# AMI resolvida dinamicamente via SSM (sempre pega a versão mais recente)
ImageId: !Ref ImagemAMI  # parâmetro do tipo SSM::Parameter::Value

# Output exportável para uso em outras stacks
Export:
  Name: !Sub "${AWS::StackName}-Bucket"
```

---

## Erros Encontrados e Soluções

### ❌ `ROLLBACK_COMPLETE` logo após criar

**Causa:** Nome de bucket S3 já existia globalmente (nomes S3 são únicos na AWS toda).

**Solução:** Incluir `${AWS::AccountId}` no nome do bucket garante unicidade global.

```yaml
# Antes (pode conflitar)
BucketName: meu-bucket-lab

# Depois (único por conta)
BucketName: !Sub "dio-lab-${NomeAmbiente}-${AWS::AccountId}"
```

### ❌ `UPDATE_ROLLBACK_FAILED`

**Causa:** Tentativa de renomear um bucket S3 já existente (S3 não suporta rename).

**Solução:** Recursos que não suportam atualização exigem **substituição** — o CloudFormation deleta e recria. Isso aparece como `Replacement: True` no Change Set preview. Sempre revisar o Change Set antes de confirmar updates.

### ❌ Template inválido: `Template format error`

**Causa:** Indentação incorreta no YAML (mistura de tabs e espaços).

**Solução:** Configurar o editor para usar sempre **espaços** (não tabs) em arquivos YAML. O VS Code tem essa configuração por tipo de arquivo.

---

## Insights e Boas Práticas

### 🔑 Separação de responsabilidades com Nested Stacks

Para projetos maiores, separar em múltiplos templates (rede, banco, aplicação) e conectá-los via `AWS::CloudFormation::Stack`. Facilita manutenção e permite reuso.

### 🔑 Drift Detection

O CloudFormation detecta **drift**: quando um recurso foi alterado manualmente fora da stack. Usar regularmente para garantir que a infraestrutura real bate com o template.

### 🔑 Change Sets são obrigatórios em produção

Nunca aplicar um update diretamente em prod. Sempre criar um Change Set, revisar o que será criado/modificado/deletado, e só então executar.

### 🔑 Parâmetros com `AllowedValues`

Restringir os valores aceitos nos parâmetros evita erros humanos durante o deploy:

```yaml
NomeAmbiente:
  Type: String
  AllowedValues: [dev, staging, prod]
```

### 🔑 Tags em todos os recursos

Tagear todos os recursos com projeto, ambiente e responsável. Facilita gestão de custos e auditoria.

```yaml
Tags:
  - Key: Projeto
    Value: DIO-CloudFormation-Lab
  - Key: Ambiente
    Value: !Ref NomeAmbiente
```

### 🔑 CloudFormation vs Terraform

| | CloudFormation | Terraform |
|---|---|---|
| **Provider** | Exclusivo AWS | Multi-cloud |
| **Linguagem** | YAML / JSON | HCL |
| **State file** | Gerenciado pela AWS | Gerenciado pelo time (risco!) |
| **Rollback automático** | Sim, nativo | Não (precisa de workaround) |
| **Curva de aprendizado** | Menor para quem já usa AWS | Maior, mas mais portável |

---

## Referências

- [Documentação oficial AWS CloudFormation](https://docs.aws.amazon.com/cloudformation/)
- [Referência de tipos de recursos](https://docs.aws.amazon.com/AWSCloudFormation/latest/UserGuide/aws-template-resource-type-ref.html)
- [Funções intrínsecas](https://docs.aws.amazon.com/AWSCloudFormation/latest/UserGuide/intrinsic-function-reference.html)
- [AWS CloudFormation Best Practices](https://docs.aws.amazon.com/AWSCloudFormation/latest/UserGuide/best-practices.html)
- [DIO — Bootcamp AWS Cloud Practitioner](https://www.dio.me/)
