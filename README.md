# Nexus Engine

Base inicial de um editor de jogos **nativo para iOS**, em desenvolvimento. Este repositório não é ainda uma engine completa nem um produto pronto para distribuição.

## O que existe

- Aplicativo SwiftUI para iOS 17+, com projetos locais independentes em JSON e gravação atômica.
- Cena 3D SceneKit com cubo, esfera, plano, cilindro, luz e câmera; hierarquia, seleção pela lista e edição numérica de transformações.
- Visualização superior ortográfica da mesma cena 3D (não é um editor 2D).
- Salvamento automático ao alterar dados, salvamento manual e aviso de erro; projetos ilegíveis não ocultam os demais.
- Testes unitários iniciais para persistência e isolamento e workflow de testes no simulador.

A câmera de edição usa os gestos nativos do SceneKit. Rotação é em radianos. Os projetos ficam em Documents/NexusProjects; não há exclusão ou recuperação implementadas. A cena é reconstruída ao alterar propriedades; desempenho em cenas grandes ainda não foi medido.

## Compilar e testar

Em um Mac com Xcode, simulador iOS e [XcodeGen](https://github.com/yonaskolb/XcodeGen):

```sh
brew install xcodegen
xcodegen generate
open NexusEngine.xcodeproj
```

Selecione o esquema `NexusEngine` e um simulador, e execute **Product > Test** ou **Run**. Para instalar em iPhone físico, configure uma equipe e um identificador de bundle único em Signing & Capabilities. Distribuição requer assinatura e provisionamento Apple apropriados. O projeto Xcode é gerado a partir de `project.yml` e não é versionado.

## Estado e próximos passos

Consulte [arquitetura e roteiro](docs/ARQUITETURA.md). Não existem ainda editor 2D, física, animação, importação de assets, play, scripts, IA, exportação ou integração GitHub no aplicativo. Não há botões que finjam executar esses recursos. A execução dos testes e a validação no iPhone exigem macOS/Xcode; o workflow de CI é a primeira verificação automatizada disponível.
