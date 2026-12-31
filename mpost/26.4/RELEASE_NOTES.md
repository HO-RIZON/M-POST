# M-POST · Java 26.4 Preview

M-POST is an unofficial project. It is not approved by or associated with Mojang or Microsoft.

[한국어](USAGE.ko.md) · [English](USAGE.en.md)

Install the Runtime ZIP directly in resourcepacks and the Commands ZIP in the world's datapacks folder. The runtime includes the M-POST text vertex shader. The GLSL receiver validates arbitrary payloads against the sender checksum.

## 26.4 호환 변경 · Compatibility

26.4용 포스트 이펙트는 `minecraft:core/screentriangle`을 사용합니다. 텍스트 정점 셰이더는 새 조명 및 안개 설정에 맞춰 통신용 글리프를 구별합니다. 26.3 팩을 설치한 월드에서는 기존 버전을 중지하고 두 기본 팩과 사용 중인 Vitals 팩을 모두 교체하세요.

Post effects use `minecraft:core/screentriangle`. The text vertex shader follows the new fog and lighting settings when routing communication glyphs. To upgrade from 26.3, stop the previous version and replace both base packs and any installed Vitals packs together.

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

## Requirements and limitations

Publisher and support · RA-IDER (GitHub: HO-RIZON)

Support email · [hurb.project.contact@gmail.com](mailto:hurb.project.contact@gmail.com) · Discord `@ra_ider`

| Component | Requirement |
|---|---|
| Game | Minecraft Java Edition 26.4, single-player world with commands enabled |
| Base packs | Matching Runtime resource pack (format 104.0) and Commands data pack (format 129.0) |
| Rendering | The client must load the M-POST text vertex shader and run post effects. |
| Render size | Corner Display input and the bus together require an internal render target at least 158 pixels wide and 235 pixels high. These thresholds come from code checks. |
| Tools | The ZIPs run in vanilla without mods, plugins or Python. Source builds use Python 3.10+ and Pillow. |

**Tested configuration** — Java 26.4.1 on macOS, Apple M1. The initial 26.4 release and other patches are unverified. Minimum CPU, GPU and memory requirements have not been measured. Windows, Linux, other GPUs and sustained heavy workloads remain unverified.

- Support covers single-player. Signal pixels may be visible at the top of the screen.
- Packs overriding `minecraft:end_of_frame` or `minecraft:core/text` can interrupt reception or scene restoration. Place the matching Vitals Health and Hunger packs above Runtime.
- CMD sends to GLSL. ACKs stay on the GPU, so commands cannot query delivery status.
- Tick and frame rates differ. Pauses or slow rendering can skip intermediate values. Keep authoritative state in CMD and resend the latest snapshot on resume.
