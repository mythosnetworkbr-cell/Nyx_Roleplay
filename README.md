# NYX CITY — Android 3D

Protótipo de jogo de ação e mundo aberto em terceira pessoa, desenvolvido em Godot 4 para Android, com renderização mobile usando Compatibility / OpenGL.

## Primeira versão jogável
- Cidade 3D procedural low-poly, sem dependência de pacotes de modelos externos.
- Personagem controlável em terceira pessoa.
- Controles touch na tela: direcional, correr, pular, ação, golpe e empregos.
- Dinheiro e primeira missão de entrega com recompensa.
- Pontos de interesse: central NYX, hospital, delegacia, garagem e pontos de emprego.
- Teclas WASD, Shift, Espaço, E e F para teste no PC.

## Abrir
1. Instale Godot 4.3 ou superior.
2. Importe a pasta `game/` pelo Project Manager.
3. Execute `main.tscn`.

## Android
O workflow `.github/workflows/build-nyx-city-android.yml` prepara o ambiente Godot/Android e tenta exportar o APK. Para exportação Android, os templates oficiais do Godot e o Android SDK devem estar disponíveis no runner.

## Próximas etapas
Veículos dirigíveis, NPCs com IA, combate completo, lojas/interiores, mapa/minimapa, salvamento persistente, áudio, animações e multiplayer online ainda não fazem parte deste protótipo inicial.
