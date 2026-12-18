# M-POST · Third-party material

M-POST is an unofficial project. It is not approved by or associated with Mojang or Microsoft.

Apache-2.0 covers the original M-POST files. Minecraft belongs to its respective rights holders. The local build reads the installed Java 26.3 client. Keep the generated runtime ZIP on your own machine.

Minecraft Java 26.3의 assets/minecraft/shaders/core/text.vsh 1–27행은 텍스트 렌더링에 필요한 입출력과 의존성을 선언합니다. 28–39행은 정점 위치와 색상, 텍스처 좌표를 계산합니다. 로컬 빌더는 두 구간 사이에 M-POST 함수를 추가하고 39행 직전에 그 함수를 호출합니다. 생성한 Runtime ZIP은 개인 설치용입니다.

In Java 26.3, lines 1–27 of assets/minecraft/shaders/core/text.vsh declare the text rendering interface and dependencies. Lines 28–39 compute position, color and texture coordinates. The local builder adds the M-POST function between these sections and calls it before line 39.
