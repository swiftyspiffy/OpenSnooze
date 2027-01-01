# Desenvolvimento

[Todos os guias](README.md) · [Construir e testar](#build-and-test) · [Tradução](#translating-the-app) · [AirMini](#checking-airmini-bluetooth-compatibility) · [API para clientes](#client-api) · [Lista de verificação para revisão](Review.md)

<a name="build-and-test"></a>

## Construir e testar

Abra o arquivo OpenSnooze.xcodeproj no Xcode. O aplicativo utiliza o HealthKit. O aplicativo iOS e a extensão de widget utilizam group.com.swiftyspiffy.OpenSnooze. O aplicativo para Apple Watch integrado possui o identificador de pacote com.swiftyspiffy.OpenSnooze.watchkitapp e precisa de seu próprio perfil de assinatura para distribuição. O XcodeGen regenera o projeto a partir de project.yml quando a lista de arquivos ou as configurações de compilação são alteradas. Apenas dados sintéticos devem estar neste repositório.

As ilustrações em inglês usam as mesmas visualizações SwiftUI do app. Após alterar um exemplo, execute o comando de [RenderExamples.swift](../../../Guides/RenderExamples.swift) em um Mac e inclua as imagens atualizadas no commit.

```sh
swift test
xcodebuild -project OpenSnooze.xcodeproj -scheme OpenSnooze -configuration Debug -destination 'generic/platform=iOS Simulator' CODE_SIGNING_ALLOWED=NO build
xcodebuild -project OpenSnooze.xcodeproj -scheme OpenSnooze -configuration Release -destination 'generic/platform=iOS' CODE_SIGNING_ALLOWED=NO build
```

Adaptamos o protocolo Bluetooth e o decodificador de resumo do AirSense, licenciados sob a licença MIT, de Marcelo Oliveira de Araujo [projeto hass-resmed-airsense](https://github.com/maroliar/hass-resmed-airsense/tree/01dae572e9fe0732905e11427fed826266f91354). A implementação OpenSnooze em Swift utiliza BigInt 6.0.1, CryptoKit, CommonCrypto e Security. Consulte [avisos de terceiros](../../../App/AirSenseNotices.txt). Os testes utilizam pares sintéticos, quadros criptografados, alterações de sessão, estado de monitoramento restaurado e fragmentos de resumo. Nunca inclua materiais de pareamento reais ou capturas de terapia no código.

Escrevemos o leitor Transcend Micro em Swift, utilizando [Notas públicas do protocolo de sjbowden](https://github.com/sjbowden/transcend-mini-CPAP/blob/main/PROTOCOL.md). Nenhum dos leitores Bluetooth possui um SDK fornecido pelo fabricante.

A camada de dados foi testada em uma instância local do HMS-CPAP 9.1.1, utilizando sessões simuladas, além de arquivos ZIP de contas myAir, relatórios em PDF e JSON, e capturas da Transcend Micro. A leitura direta via Bluetooth, a integração com o HealthKit, a atualização de widgets e a entrega de notificações precisam ser testados em um dispositivo autenticado.

<a name="translating-the-app"></a>

## Traduzindo o aplicativo

O aplicativo, o aplicativo para dispositivos vestíveis e os widgets compartilham [Localizable.xcstrings](../../../Localization/Localizable.xcstrings). O aplicativo iOS também utiliza [InfoPlist.xcstrings](../../../Localization/InfoPlist.xcstrings) para solicitar permissões e [AppShortcuts.xcstrings](../../../Localization/AppShortcuts.xcstrings) para frases do Siri.

Utilize literais de string SwiftUI ou `String(localized:)` para frases completas. Mantenha os identificadores, campos de exportação e nomes de eventos estáveis. Para rótulos derivados de valores armazenados, adicione uma entrada manual e utilize `localizedTitle` ou `localizedLabel` no momento da exibição. Verifique o contexto antes de traduzir termos como vazamento, pressão e sessão. As traduções iniciais foram realizadas com auxílio de máquina e precisam de revisão por falantes nativos.

Para extrair novas strings, utilize o Xcode. Execute essas verificações a partir da raiz do projeto, utilizando o Python 3.9 ou uma versão posterior.

```sh
python3 tools/localization/validate_catalog.py
python3 -m unittest discover -s tools/localization
```

Para verificar as strings extraídas pelo compilador e as traduções em todos os três pacotes compilados, adicione `-derivedDataPath build` à configuração de compilação para o simulador em modo de depuração, e então execute.

```sh
python3 tools/localization/validate_catalog.py \
    --stringsdata-root build/Build/Intermediates.noindex/OpenSnooze.build \
    --app build/Build/Products/Debug-iphonesimulator/OpenSnooze.app
```

Uma ferramenta de desenvolvimento opcional lista as strings da interface do usuário que não foram traduzidas, com a indicação `python3 tools/localization/translate_catalog.py`. Adicione `--language es --write` para criar rascunhos do texto em espanhol ausente, utilizando uma instância local do Ollama em execução `translategemma:12b`. Revise os rascunhos no Xcode antes de marcá-los como traduzidos. Trate as formas no plural, os prompts de permissão e as frases do Siri separadamente. O aplicativo utiliza apenas as traduções incluídas.

<a name="checking-airmini-bluetooth-compatibility"></a>

## Verificação da compatibilidade Bluetooth do AirMini

Em uma versão de depuração (Debug), escolha **Ajustes → Aparelhos → AirMini → Verificar a compatibilidade Bluetooth**. A versão para a App Store oferece capturas de tela, manuais e importação de arquivos. Esta opção, que é opcional, utiliza o Core Bluetooth. Ela não permite a importação de dados de noites de uso.

1. Após a sua sessão, deixe o AirMini ligado. Mantenha a conexão Bluetooth existente nas configurações. Caso contrário, pressione o botão Bluetooth do AirMini e procure pela luz azul piscando.
2. Toque em **Encontre o meu AirMini**. Selecione apenas o equipamento que você reconhece. Se o nome tiver seis dígitos, compare-os com o final do número de série. Outros equipamentos ResMed podem aparecer. Cancele qualquer solicitação de emparelhamento inesperada.
3. O OpenSnooze lista os serviços e as propriedades características visíveis para o iOS, e então encerra sua própria conexão. Ele não envia comandos para a máquina e não lê valores das propriedades nem se inscreve para receber atualizações. **Veja detalhes técnicos** mostra o texto exato disponível através de **Compartilhar resultados de verificação**. O compartilhamento é opcional. O relatório contém o método de descoberta, os UUIDs dos serviços e das propriedades, e as propriedades. Ele omite nomes, identificadores do dispositivo, anúncios e dados do sono.

O [Manual do AirMini, páginas 27–28](https://document.resmed.com/en-us/documents/products/machine/airmini/user-guide/airmini_user-guide_amer_eng.pdf#page=27) lista o rádio BT121 e o GATT. [A Apple oferece suporte ao protocolo GATT tanto na versão "Classic" quanto na versão "LE"](https://developer.apple.com/videos/play/wwdc2019/901/). É conhecido que [Implementações do AirMini](https://github.com/ananthb/airsupply/blob/main/docs/protocol.md) utilizam Bluetooth serial ou iAP2 para dados de terapia. Ainda não está disponível um mapeamento verificado entre as características GATT e os registros de terapia.

A verificação procura por anúncios próximos e conexões de sistema que correspondam aos serviços selecionados. [FD56](https://www.bluetooth.com/wp-content/uploads/Files/Specification/HTML/Assigned_Numbers/out/en/index-en.html) identifica a ResMed. [1A700001](https://github.com/plusmalias/rfwatch/blob/60abc7f6fcdc7b0f0e523eefb97a1b124aaf049c/core/src/main/resources/devices/uuid128.tsv#L125) é uma dica da comunidade não verificada. Nenhum dos dois identifica um modelo específico. A presença de um par "escrever e notificar/indicar" em um serviço não padrão exige investigação, mas não pode determinar a compatibilidade do protocolo. Uma verificação negativa é inconclusiva, pois o iOS pode filtrar serviços e a verificação ignora nomes de dispositivos não reconhecidos.

## Versão de desenvolvimento do AirMini com suporte a Bluetooth

O projeto padrão exclui o protocolo do acessório AirMini e suas dependências de SDK. Para testes de hardware local, gere o projeto separado com `xcodegen generate --spec project-airmini.yml` e utilize o esquema OpenSnooze em OpenSnoozeAirMini.xcodeproj, selecionando a opção "Debug". Utilize o projeto padrão para distribuição via TestFlight e App Store. [Documentação de Acessórios Externos da Apple](https://developer.apple.com/documentation/externalaccessory) explica a autorização do fabricante. Confirme a aprovação MFi da ResMed e revise as informações sobre criptografia antes de distribuir o suporte para acessórios.

O projeto de desenvolvimento utiliza [AirMiniKit](https://github.com/psychoticbeef/AirMiniKit) 0.1.0 e [libairmini](https://github.com/psychoticbeef/libairmini) através do iOS External Accessory e com.resmed.rpc. Consulte o [licenças](../../../AirMiniDevelopment/AirMiniNotices.txt). O OpenSnooze utiliza diretamente o transporte e o wrapper do dispositivo. Ele armazena as chaves de reconexão no Keychain local quando um identificador de acessório estável está disponível. Ele não armazena a chave de quatro dígitos nem as mensagens brutas.

Após uma sessão, feche o aplicativo AirMini, abra **AirMini → Leia via Bluetooth**, pressione o botão Bluetooth do aparelho e selecione-o no seletor do iOS. Na primeira conexão, insira os quatro dígitos localizados na parte traseira do aparelho ([Guia para iOS da ResMed](https://document.resmed.com/documents/products/machine/airmini/patient-ehelp/airmini_patient-ehelp-ios_row_eng.pdf#page=8)). Mantenha a tela aberta. O OpenSnooze solicita até 30 dias de dados de eventos da máscara, eventos respiratórios, pressão de um minuto e vazamentos. Ele encerra a conexão antes da revisão e descarta transferências interrompidas. Nenhum controle de terapia é exibido.

<a name="client-api"></a>

## API para clientes

Somente arquivos de distribuição criados com a equipe e o identificador de pacote oficiais do OpenSnooze podem usar a API de produção. Em versões de desenvolvimento, simuladores e forks com configurações próprias de assinatura, as contagens anônimas ficam desativadas e os comentários só podem ser visualizados. Para testar os envios localmente, use o transporte de teste em `SupportTests.swift`.

O serviço é mantido separadamente em opensnooze.app. Ambas as requisições utilizam JSON sobre HTTPS, sem cookies, credenciais, identificadores de cliente persistentes ou redirecionamentos. Uma resposta bem-sucedida deve ser HTTP 204 ou uma resposta 2xx com `{"accepted":true}`. Outras respostas, incluindo HTML, não são consideradas válidas. Um código 413 solicita que o remetente reduza o tamanho do relatório ou remova a imagem.

| Endpoint POST | Corpo |
| --- | --- |
| `https://opensnooze.app/api/metrics` | `version`, `build` e `counts` com totais diferentes de zero para `launches`, `samplesOpened`, `importsSaved` e `errors`, além de 17 categorias de tela e 11 categorias de problemas definidas em `AppCount`. As contagens são armazenadas temporariamente na memória por até um minuto e são descartadas quando o aplicativo é minimizado. Lotes com erros são descartados. |
| `https://opensnooze.app/api/feedback` | `category` (problema, ideia, pergunta, outro) e `message`. Um problema conhecido pode ser enviado sem precisar digitar. Para as respostas, adicione apenas `email`. Sem um endereço de e-mail, os campos opcionais são: `context` (tela, problema), `app` (versão, build, sistema), `recentScreens`, `developerLogs` (até 2.000 etapas revisadas), `logs` (eventos de diagnóstico revisados com tempos decorridos, rótulos corrigidos, tipo de destino, status HTTP, código de erro de rede e tempo de repetição) e `screenshotJPEG` (Base64, até 1600 pixels no lado mais longo e 3 MB antes da codificação). |

O serviço utiliza o endereço de rede armazenado na memória para limitar a taxa de transferência. Ele armazena apenas os totais de uso diários por 365 dias, agrupados por versão e build para os quatro contadores originais, e em todos os builds para cada nova categoria. Os comentários são separados e expiram após 90 dias. Verifique as informações de privacidade do aplicativo em relação a esses fluxos antes do lançamento. O manifesto de privacidade incluído registra o uso das preferências do aplicativo. Os testes utilizam um transporte injetado e dados sintéticos.

[Todos os guias](README.md)

---

<p align="center">
  <a href="../../../Guides/Development.md">English</a>&nbsp; <a href="../../bg/Guides/Development.md">Български</a>&nbsp; <a href="../../de/Guides/Development.md">Deutsch</a>&nbsp; <a href="../../es/Guides/Development.md">Español</a>&nbsp; <a href="../../fr/Guides/Development.md">Français</a>&nbsp; <a href="../../it/Guides/Development.md">Italiano</a>&nbsp; <a href="../../ja/Guides/Development.md">日本語</a><br>
  <a href="../../ko/Guides/Development.md">한국어</a>&nbsp; <strong>Português&nbsp;(Brasil)</strong>&nbsp; <a href="../../ru/Guides/Development.md">Русский</a>&nbsp; <a href="../../fi/Guides/Development.md">Suomi</a>&nbsp; <a href="../../uk/Guides/Development.md">Українська</a>&nbsp; <a href="../../zh-Hans/Guides/Development.md">简体中文</a>
</p>
