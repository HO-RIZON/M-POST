# M-POST · Minecraft Java 26.4

M-POST is an unofficial project. It is not approved by or associated with Mojang or Microsoft.

이 폴더에는 바닐라 포스트 이펙트 간 IPC와 CMD → GLSL 입력을 구현한 후보 팩이 있다. 테스트용 데이터 Display 두 개는 같은 채널에서 서로 다른 패킷을 보낸다. 세 번째 Display는 CMD에서 GPU로 수신 허용 상태를 보낸다. 수신 셰이더는 데이터를 자기 메모리에 복사한 뒤 GPU 내부 ACK를 게시한다.

[한국어 사용 설명서](USAGE.ko.md) · [English guide](USAGE.en.md)

## 설치 파일 · Downloads

[Runtime resource pack](M-POST-Runtime-Candidate-26.4.zip?raw=true) · [Commands data pack](M-POST-Commands-26.4.zip?raw=true) · [Vitals](examples/vitals/dist/) · [Release notes](RELEASE_NOTES.md)

같은 버전의 두 기본 팩을 설치합니다. 체력·허기 예제를 사용하려면 같은 버전의 Vitals 팩 세 개도 추가하세요.

Use both base packs from the same version. Add the three matching Vitals packs to run the health and hunger example.

## 실행 사양과 기술적 한계

제작·배포 및 지원 · RA-IDER (GitHub: HO-RIZON)

문의 이메일 · [hurb.project.contact@gmail.com](mailto:hurb.project.contact@gmail.com) · Discord `@ra_ider`

| 항목 | 사용 조건 |
|---|---|
| 게임 | Minecraft Java Edition 26.4, 명령어를 사용할 수 있는 싱글플레이 월드 |
| 기본 팩 | 같은 배포 버전의 Runtime 리소스팩과 Commands 데이터팩. 각각 팩 형식 104.0과 129.0을 사용합니다. |
| 렌더링 | 기본 텍스트 정점 셰이더를 M-POST 버전으로 교체하고 포스트 이펙트를 실행할 수 있어야 합니다. |
| 화면 크기 | 구석 Display 입력과 통신 버스를 함께 쓸 때 내부 렌더 타깃은 가로 158픽셀 이상, 세로 235픽셀 이상이어야 합니다. 이 값은 코드상 크기 검사 기준입니다. |
| 설치 도구 | 배포 ZIP은 바닐라 클라이언트에서 바로 사용합니다. 모드·플러그인·Python 설치가 필요 없습니다. 소스 빌드에는 Python 3.10 이상과 Pillow를 사용합니다. |

**확인한 환경**은 Minecraft Java 26.4.1, macOS, Apple M1입니다. 26.4 최초 릴리즈와 다른 패치 버전은 미검증입니다. CPU·GPU·메모리의 최소 사양은 별도로 측정하지 않았습니다. Windows·Linux, 다른 GPU 및 장시간 고부하 환경에서의 동작은 미검증입니다.

- 현재 지원 범위는 싱글플레이입니다. 화면 상단에 통신 픽셀이 보일 수 있습니다.
- 다른 팩이 `minecraft:end_of_frame` 또는 `minecraft:core/text`를 덮어쓰면 수신이나 화면 복구가 중단될 수 있습니다. Vitals 예제는 같은 버전의 Health와 Hunger를 Runtime보다 위에 두세요.
- CMD에서 GLSL로만 전송합니다. ACK는 GPU 내부에서 처리하므로 명령어에서 수신 성공을 조회할 수 없습니다.
- 틱과 렌더 프레임의 속도 차이, 일시정지 또는 프레임 저하로 중간 값이 누락될 수 있습니다. 중요한 상태는 CMD에 유지하고 복귀 시 최신 값을 다시 보내세요.

## 직접 실행

명령을 사용할 수 있는 싱글플레이 테스트 월드에서 아래 두 ZIP을 함께 사용한다.

| 파일 | 설치 위치 |
| --- | --- |
| `M-POST-Runtime-Candidate-26.4.zip` | 클라이언트의 `resourcepacks/` |
| `M-POST-Commands-26.4.zip` | 테스트 월드의 `datapacks/` |

리소스 팩 목록에서 이전 EOF·AB 실험 팩을 끄고 Runtime Candidate를 켠다. 이전 프로브가 등록된 전용 테스트 월드에서는 한 번 `/posteffect clear @s`를 실행하면 플레이어의 기존 후처리 목록이 모두 비워진다. `/reload` 후 아래 명령 하나로 시작한다. 새 데이터팩이 목록에서 비활성으로 표시되면 `/datapack enable "file/M-POST-Commands-26.4.zip"`로 활성화한다.

| 명령 | 확인할 결과 |
| --- | --- |
| `/function mpost:start_multichannel_short` | 채널 17·18에 데이터 A·B를 등록한다. 위쪽 상태 표시에서 기본 Register의 4개 흐름이 청록색으로 바뀐다. |
| `/function mpost:start_multichannel_dense` | 같은 네 흐름에서 각각 3,072바이트를 전송한다. |
| `/function mpost:corner/expand_short` 또는 `/function mpost:corner/expand_dense` | 시작 모드에 맞는 명령을 실행하면 양쪽 채널에 Register 1용 Display를 생성한다. 총 8개 흐름에 서로 다른 패킷이 노출된다. |
| `/function mpost:corner/shrink` | 양쪽 채널의 Register 1용 Display를 제거한다. 먼저 수신한 패킷은 GPU에서 처리를 마칠 수 있다. |
| `/function mpost:start_corner` | 채널 17·18의 데이터 A·B와 제어 Display를 같은 월드 좌표에 배치한다. 화면 왼쪽 위에 채널별 점 두 줄이 생긴다. 왼쪽 상태 띠는 위가 17/A, 아래가 18/B다. |
| `/function mpost:start_corner_dense` | 두 채널에서 데이터 Display 네 개가 각각 512개 점과 그림자로 서로 다른 3,072바이트 패턴을 표시한다. 두 상태 띠가 청록색이면 선택된 두 패킷의 수신 체크섬과 GPU 내부 ACK가 확인된 것이다. |
| `/function mpost:corner/show_registers` | 구석 시험 중 각 채널의 Register 1에 데이터 A·B·제어 Display를 추가한다. 위에서부터 17/0, 17/1, 18/0, 18/1 네 줄이 보인다. |
| `/function mpost:start_display` | 정면의 두 데이터 Display가 서로 다른 값을 전송한다. 채팅을 닫으면 왼쪽의 위·아래 띠가 각각 청록색이 된다. |
| `/function mpost:display/pause_b` → `/function mpost:display/next_b` → `/function mpost:display/next` | 위 띠의 패킷 번호만 2로 바뀐다. 아래 띠는 마지막으로 확인한 번호 1을 유지한다. |
| `/function mpost:display/resume_b` | 아래 띠의 번호도 2가 된다. |
| `/function mpost:display/extra` → `/function mpost:display/shrink` | 채널 17에 Register 1용 엔티티를 추가해 윗줄로 세 번째 패킷을 전송한다. 다음 명령이 추가 엔티티를 제거한다. |
| `/function mpost:start_dense` | 각각 512개 점 글리프로 3,072바이트를 보낸다. 제자리에서 같은 방향을 본다. 두 띠가 모두 청록색이면 각각의 전체 체크섬과 ACK가 확인된 것이다. |
| `/function mpost:start` | GPU 송신·수신만 따로 확인한다. 청록색 띠 하나가 표시된다. |
| `/function mpost:stop` | 시험 엔티티를 제거하고 관리 상태와 Register를 정리한다. 종료 처리를 위한 halt와 EOF가 등록된다. |

청록색은 송신 데이터와 **수신자가 순서대로 복사한 전체 데이터**의 체크섬이 일치하고 마지막 ACK까지 처리된 상태다. 주황색은 대기 또는 전송 중, 빨간색은 거절·만료·체크섬 불일치다. 띠 아래 18칸은 왼쪽부터 전송 번호 16비트와 물리 뱅크 번호 2비트다. 흰칸이 1이고 낮은 비트가 먼저 온다. 위쪽 가는 줄은 관측 누락 번호 수와 반복 노출 횟수를 각각 16비트로 표시한다.

다채널 시험의 상태 표시는 왼쪽 위 통신점 오른쪽에 있다. 위에서부터 17/0 A·B, 17/1 A·B, 18/0 A·B, 18/1 A·B 순서다. 색상 칸에 이어 전송 번호 16비트와 Register 뱅크 2비트를 표시한다. 시작 시 자동으로 붙는 CMD 틱 감시 점 아래에는 노란색·녹색·빨간색 사각형이 있다. 각각 초기 관측 대기, 최근 갱신, 60프레임 동안 RGB 변화 없음이다.

Display는 명령을 실행한 위치와 시선을 기준으로 배치된다. 시선을 돌린 뒤에는 시작 명령으로 다시 배치할 수 있다. 시험 함수는 같은 월드 안의 `mpost_fixture` 태그를 공유하므로 1인용 테스트 월드에서 사용한다.

## 구현과 재현

- [리소스팩 소스](runtime/) · [데이터팩 소스](commands/) · [빌드](build_runtime.py)
- `python3 mpost/26.4/build_runtime.py`로 ZIP 두 개를 생성한다. `--timeout N`은 이 프로필에서 마지막 진행 후 기다릴 유효 프레임 수다. 기본 빌드의 120은 실험값이다.
- [GPU 검사](../../tests/mpost/26.4/check_runtime_gpu.py)는 바닐라 26.4.1 JAR를 인자로 받는다. [바닐라 ZIP 검사](../../tests/mpost/26.4/check_vanilla.py)는 26.4.1 테스트 월드 경로를 받아 새 임시 월드를 만든다. 기존 월드에서는 버전과 월드 생성 설정만 읽는다. Python·Pillow·Java 테스트 드라이버는 개발 도구다.

## 이전 EOF 전송 프로브

Minecraft Java 26.4용 바닐라 리소스팩이다. 독립 GLSL 효과가 `minecraft:main`을 통해 64비트 시험 데이터를 전달하고, EOF가 덮어쓴 픽셀을 복원하는 경로를 검증한다. 파이썬은 개발용 GPU 검사에만 사용한다.

## 확대판으로 화면 복원 비교

이전 EOF 프로브는 별도 설치 ZIP으로 제공하지 않는다. [프로브 원본 폴더](resourcepack/)를 리소스팩 폴더에 복사하고 활성화한다. Runtime과 다른 EOF 팩은 이 비교를 하는 동안 끈다. 확대판은 화면 모서리 안쪽에 24×24 색 블록 4개를 사용한다. 각 블록 중앙의 RGBA를 읽으며 EOF에서는 96×24 전체 영역을 원래 픽셀로 복원한다.

```mcfunction
/posteffect remove @s mpost_probe:inspect
/posteffect add @s mpost_probe:publish
/posteffect remove @s minecraft:end_of_frame
```

채팅을 닫고 색 블록 4개를 확인한다. 그런 다음 `/posteffect add @s minecraft:end_of_frame`을 입력하고 채팅을 닫았을 때 같은 자리에서 4개 모두 사라지는지 확인한다. 수신 효과는 이 복원 비교에 필수가 아니다.

## Minecraft에서 실행

`mpost/26.4/resourcepack/` 폴더를 `pack.mcmeta`가 바로 아래에 있도록 Minecraft의 리소스팩 폴더에 복사하고 활성화한다. 명령어가 허용된 테스트 월드에서 실행한다. 이 팩은 `minecraft:end_of_frame`을 정의하므로 같은 ID를 정의하는 기존 EOF 실험 팩은 끈다.

아래 순서로 등록한다. `inspect`는 화면 왼쪽 중앙에 진단 띠가 필요할 때만 등록한다.

```mcfunction
/posteffect add @s mpost_probe:publish
/posteffect add @s mpost_probe:consume
/posteffect add @s mpost_probe:inspect
/posteffect add @s minecraft:end_of_frame
```

| 진단 띠 | 판정 |
| --- | --- |
| 청록 | 수신 효과가 8바이트를 검사하고 GPU 내부 소비 상태를 기록했다. |
| 주황 | 8바이트는 일치하며 아직 수신 효과가 확인하지 않았다. |
| 빨강 | 표식은 맞지만 시험 데이터가 손상됐다. |
| 파랑 | 진단 효과 실행 시 Main에 유효한 표식이 없었다. |

`inspect`를 등록하면 진단 띠 자체는 의도적으로 화면에 남는다. 화면 복원을 비교할 때는 `/posteffect remove @s mpost_probe:inspect`로 끈다. 모든 송신·수신 효과 뒤에 같은 ID의 EOF를 등록해야 버스 픽셀이 복원된다. 정리할 때는 송신 효과부터 제거한다. 다른 후처리 등록은 유지한다.

```mcfunction
/posteffect remove @s mpost_probe:publish
/posteffect remove @s mpost_probe:consume
/posteffect remove @s mpost_probe:inspect
/posteffect remove @s minecraft:end_of_frame
```

## GPU 검사

macOS 그래픽 세션에서 설치된 바닐라 26.4.1 클라이언트 JAR를 사용한다. 검사는 리소스팩의 JSON과 GLSL, JAR의 기본 화면 버텍스 셰이더와 블릿 셰이더를 실제 OpenGL GPU에서 실행한다. JAR의 화면 버텍스 셰이더에서 OpenGL에 맞춰 내장 변수 이름을 치환한다. Minecraft 클라이언트 실행 절차는 별도다.

```sh
python3 tests/mpost/26.4/check_eof_gpu.py \
  "$HOME/Library/Application Support/minecraft/versions/26.4.1/26.4.1.jar"
```
