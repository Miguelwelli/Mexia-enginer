# Arquitetura e plano técnico

## Escolha inicial

SwiftUI fornece interface e integração nativas com iOS; SceneKit oferece cena 3D, geometria e controles de câmera integrados, com aceleração do sistema em dispositivos compatíveis. O modelo de projeto é separado da apresentação e persistido em diretórios por UUID. Projetos 2D usam SpriteKit para retângulos editáveis e física básica; a visualização ortográfica em projetos 3D continua sendo apenas outra câmera 3D. A simulação recria uma cena temporária a partir do modelo e não grava movimentos físicos.

Esta é uma escolha para começar, não uma decisão definitiva para uma engine profissional: SceneKit está depreciado pela Apple nas versões recentes de seus SDKs. Antes de investir em um runtime e ferramentas de produção, avaliar um backend Metal próprio ou integração de Godot, com protótipos e medições em aparelhos reais. O modelo persistido não deve depender de tipos SceneKit, facilitando a substituição do renderer. Nenhuma promessa de desempenho ou compatibilidade com projetos grandes foi validada.

## Comparação

- **Metal:** API gráfica nativa de baixo nível e acesso à GPU; oferece controle e desempenho potencial, mas exige implementar renderização, materiais, pipeline de assets e manutenção.
- **SceneKit/SpriteKit:** integração nativa e prototipagem rápida; SceneKit depreciado e limites de extensibilidade recomendam cautela. SpriteKit é uma possível opção 2D, ainda não integrada.
- **Godot:** engine aberta, com recursos 2D/3D, física e scripts; integração de editor e exportação em iOS, restrições de execução de código e uso de memória precisam de prova técnica específica. Exportação iOS de jogos exige macOS, Xcode e assinatura.
- **Unity:** runtime e ferramentas maduros, mas licenciamento, tamanho, integração de um editor dentro do iPhone e manutenção precisam de avaliação; não presumir que o editor desktop seja executável no iOS.
- **Three.js/Babylon.js:** capacidades WebGL para web/híbrido, mas uma página Safari não é aplicativo nativo; uma integração WKWebView empacotada adicionaria ponte nativa, restrições e custos de memória. Não escolhidos para esta base.
- **Vulkan:** não é API nativa do iOS; uma camada de tradução para Metal adiciona complexidade e deve ser justificada por portabilidade medida.

## Limites e evolução

1. Validar compilação, persistência, navegação e gestos em simulador e iPhones; instrumentar memória e desempenho. Adicionar migrações, recuperação e testes de interrupção antes de confiar projetos importantes ao app.
2. Definir um renderer sustentável e ampliar a edição 2D com camadas, e implementar seleção na cena, manipuladores e importação de modelos 3D com validação e limites de memória.
3. Separar cenas e componentes, adicionar undo/redo e testes; depois física, animação, materiais, áudio e terrenos com testes funcionais em dispositivo.
4. Definir runtime isolado para Play, sem alterar dados de edição. Investigar restrições de execução de código da plataforma e políticas de distribuição antes de prometer scripts arbitrários.
5. Implementar biblioteca com proveniência e licenças, e IA por provedores configuráveis: credenciais no Keychain, ferramentas limitadas, prévia, confirmação de ações destrutivas e transações reversíveis. Nada disso existe nesta versão.
6. Implementar e testar exportação web executável primeiro. Android depende do SDK e cadeia de build; iOS requer macOS/Xcode, provisionamento e assinatura. Não oferecer plataformas até que seus builds sejam comprovados.
7. Integração GitHub requer autenticação segura, tratamento de conflitos e aprovação explícita das operações remotas.

O formato atual é um único manifesto versionado por projeto, sem recursos externos, backup ou recuperação. Escrita atômica não substitui backup. Não há garantias de suporte a projetos grandes, segurança de importação, desempenho, uso de memória ou distribuição até testes apropriados.

A importação de PNG/JPEG para sprites copia arquivos limitados por tamanho e dimensões para cada projeto, com nomes gerados. Ainda faltam limpeza de arquivos órfãos, coordenação transacional entre asset e manifesto, tratamento de arquivos externos indisponíveis, catálogo e medições de memória em dispositivo.

A animação atual é um único segmento de posição, baseado em ações do SceneKit/SpriteKit e executado somente em cenas temporárias; não substitui um sistema de keyframes ou esqueletos. Scripts permanecem pendentes. A importação 3D é limitada a USDZ via SceneKit; a exportação web cobre apenas sprites e animação simples, recusando física e projetos 3D. Exportação Android e iOS permanece pendente.
