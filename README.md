# Mythøs Network — NYX Roleplay

Projeto oficial da Mythøs Network. O repositório mantém os componentes do ecossistema organizados em pastas independentes.

## NYX CITY — jogo 3D Android

A pasta `game/` contém o protótipo de jogo de ação em mundo aberto, em terceira pessoa, desenvolvido em Godot 4 para Android.

### Versão 0.1.2 em desenvolvimento
- Mundo urbano 3D procedural em estilo low-poly, otimizado para celular.
- Personagem controlável em terceira pessoa, com câmera independente e rotação por gesto de toque.
- Controles touch: direcional, correr, pular, ação, golpe e empregos.
- Dinheiro e missão inicial de entrega com recompensa.
- Veículos com carroceria, cabine e rodas visíveis; pontos de interesse: NYX Central, hospital, delegacia, garagem e locais de emprego.
- Exportação Android automatizada pelo GitHub Actions.

### Abrir o projeto
1. Instale Godot 4.8 ou superior.
2. Importe a pasta `game/` no Project Manager.
3. Execute `main.tscn`.

O APK Android é gerado pelo workflow `.github/workflows/build-nyx-city-android.yml`, quando o build estiver validado.

## Estrutura do repositório
- `game/` — jogo 3D NYX CITY em Godot.
- `app/` — aplicativo/backend auxiliar.
- `launcher/` — launcher Android.
- `server/` — servidor e configurações.
- `assets/` — identidade visual e recursos.
- `docs/` — documentação.

## Estado do jogo
Este é um protótipo inicial. Veículos dirigíveis, NPCs com IA, combate completo, interiores, minimapa, salvamento persistente, animações, áudio e multiplayer online ainda precisam ser implementados e testados antes de uma versão de lançamento.
