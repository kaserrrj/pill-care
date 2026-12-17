# 모듈 ④ DB와 Redis (Docker)

## 목표
- Docker Desktop 설치
- `compose.yaml` 하나로 PostgreSQL 18 + Redis 8을 띄우고, 다음부터는 `docker compose up -d` 한 줄로 실행
- psql, redis-cli로 접속 확인

## 해설
### Docker를 쓰는 이유
PostgreSQL을 PC에 직접 설치하면 서비스 등록, 버전 충돌, 지우기 귀찮음이 따라와요. Docker는 DB를 **격리된 상자(컨테이너)** 안에서 돌려서, 필요 없으면 상자만 치우면 끝이에요. 6단계 배포에서 서버도 같은 방식으로 띄우니 미리 익숙해지는 의미도 있어요. (이미지·컨테이너 원리는 6단계에서 그림과 함께 자세히 해요.)

- **이미지**: 설치 파일 + 실행 환경 묶음 (예: `postgres:18`)
- **컨테이너**: 이미지를 실행한 것. 지웠다 다시 만들어도 같은 상태로 시작
- **볼륨**: 컨테이너를 지워도 **데이터는 남게** 따로 빼 둔 저장 공간
- **compose**: 컨테이너 여러 개 설정을 파일 하나에 적어 두고 한 번에 실행

### 회사 PC라면 라이선스 확인
Docker Desktop은 개인·교육용과 **직원 250명 미만이면서 연매출 1천만 달러 미만** 회사는 무료, 그보다 큰 회사에서 업무 PC로 쓰면 유료 구독 대상이에요. 회사 규모가 크다면 사내 정책을 먼저 확인하세요. (대안: Rancher Desktop, Podman Desktop은 무료이고 같은 compose 파일이 거의 그대로 돌아가요.)

## 따라치기

### 1. WSL2와 Docker Desktop 설치 (PowerShell, 관리자)
Docker Desktop은 Windows 안의 리눅스(WSL2) 위에서 컨테이너를 돌려요.
```powershell
wsl --install          # WSL2 설치. 끝나면 재부팅
# 재부팅 후
winget install -e --id Docker.DockerDesktop
```
Docker Desktop 실행 → 약관 동의 → 로그인은 건너뛰어도 돼요(Skip). 왼쪽 아래 엔진 상태가 **Engine running**이면 준비 끝.
```powershell
docker version          # Client, Server 둘 다 나오면 OK
docker compose version
docker run --rm hello-world   # "Hello from Docker!" 나오면 성공
```

### 2. 설정 견본과 실제 설정 (VS Code, 저장소 루트)
`.env.example` (커밋함, 값은 예시):
```dotenv
# 복사해서 .env 로 만들고 비밀번호를 바꿔 쓰세요. .env는 커밋 금지
POSTGRES_USER=pill
POSTGRES_PASSWORD=change-me
POSTGRES_DB=pillcare
REDIS_PASSWORD=change-me
```
```bash
cp .env.example .env     # Git Bash. 그리고 .env의 change-me를 내 비밀번호로 수정
git status               # .env는 안 나오고 .env.example만 나와야 정상
```

### 3. compose.yaml (저장소 루트)
```yaml
# docker compose up -d 하면 이 파일과 같은 폴더의 .env 값을 ${...}에 채워 넣어요
services:
  postgres:
    image: postgres:18              # 공식 이미지, 메이저 버전 고정 (18.x 최신 패치)
    container_name: pill-postgres
    environment:                    # 처음 만들 때 이 계정·DB를 자동 생성
      POSTGRES_USER: ${POSTGRES_USER}
      POSTGRES_PASSWORD: ${POSTGRES_PASSWORD}
      POSTGRES_DB: ${POSTGRES_DB}
    ports:
      - "5432:5432"                 # 내PC포트:컨테이너포트 → localhost:5432로 접속
    volumes:
      # 18부터 데이터 위치가 /var/lib/postgresql/18/docker 로 바뀌어서
      # 상위 폴더 /var/lib/postgresql 을 볼륨으로 잡아요 (17 이하 예제와 다른 점)
      - pg-data:/var/lib/postgresql
    healthcheck:                    # DB가 접속 받을 준비가 됐는지 주기적으로 확인
      # $$ = compose가 치환하지 않고 컨테이너 안의 환경변수로 넘김
      test: ["CMD-SHELL", "pg_isready -U $${POSTGRES_USER} -d $${POSTGRES_DB}"]
      interval: 5s
      timeout: 3s
      retries: 10

  redis:
    image: redis:8
    container_name: pill-redis
    # 비밀번호 없이는 접속 불가
    command: ["redis-server", "--requirepass", "${REDIS_PASSWORD}"]
    ports:
      - "6379:6379"
    volumes:
      - redis-data:/data

volumes:                            # 이름 붙은 볼륨: 컨테이너를 지워도 데이터 유지
  pg-data:
  redis-data:
```

### 4. 띄우고 확인 (저장소 루트, PowerShell 권장)
```bash
docker compose up -d     # -d: 백그라운드 실행. 처음엔 이미지 내려받느라 1~2분
docker compose ps        # pill-postgres 가 (healthy), pill-redis 가 Up 이면 OK
docker compose logs postgres --tail 20   # 문제 있으면 로그부터
```

**PostgreSQL 접속** (컨테이너 안의 psql로 먼저 확인. GUI는 6번 DBeaver)
```bash
docker exec -it pill-postgres psql -U pill -d pillcare
```
```sql
select version();                          -- PostgreSQL 18.x ...
create table hello (id int, name text);
insert into hello values (1, '타이레놀');
select * from hello;
\dt                                        -- 테이블 목록 (psql 명령)
\q                                         -- 나가기
```
> Git Bash에서 `-it`가 에러 나면 앞에 `winpty`를 붙이거나 PowerShell에서 실행하세요.

**Redis 접속** (터미널로 먼저 확인. GUI는 6-2번 Redis Insight)
```bash
docker exec -it pill-redis redis-cli -a 내REDIS비밀번호 --no-auth-warning
```
```
PING                         → PONG
SET drug:1 "타이레놀"
GET drug:1
SET temp "1" EX 10           # 10초 뒤 자동 삭제 (TTL). 백엔드 캐시에서 쓸 개념
TTL temp                     # 남은 초
exit
```

### 5. 데이터가 남는지 확인
```bash
docker compose down      # 컨테이너 삭제 (볼륨은 남음)
docker compose up -d
docker exec -it pill-postgres psql -U pill -d pillcare -c "select * from hello;"
# 타이레놀이 그대로 있으면 볼륨이 제대로 동작
```
> `docker compose down -v` 는 **볼륨까지 삭제**해요. DB를 초기화하고 싶을 때만 쓰세요.

### 6. DBeaver로 PostgreSQL 접속 (앞으로 DB는 이걸로 봐요)

psql은 컨테이너 안에서 빠르게 확인할 때, **DBeaver**는 표·스키마를 눈으로 보고 SQL을 편하게 짤 때 써요. 실무의 DB 툴(Toad, Orange 등)과 같은 역할이에요.

**설치** (PowerShell 관리자)
```powershell
winget install -e --id DBeaver.DBeaver.Community   # 무료 오픈소스 버전
```

**연결 만들기**
1. DBeaver 실행 → 왼쪽 위 **플러그 모양(+) 아이콘** 또는 메뉴 **Database → New Database Connection**
2. **PostgreSQL** 선택 → Next
3. Main 탭 입력 (값은 내 `.env` 기준)
   | 항목 | 값 |
   |---|---|
   | Connect by | Host |
   | Host | `localhost` |
   | Port | `5432` (compose의 `"5432:5432"` 왼쪽 숫자) |
   | Database | `.env`의 `POSTGRES_DB` (예: `pillcare`) |
   | Authentication | Database Native |
   | Username | `.env`의 `POSTGRES_USER` (예: `pill`) |
   | Password | `.env`의 `POSTGRES_PASSWORD`, **Save password** 체크 |
4. 왼쪽 아래 **Test Connection** → 처음엔 "드라이버 파일을 내려받을까요?"(Driver files are missing) 창이 떠요 → **Download**. JDBC 드라이버(Java에서 DB에 붙는 그 드라이버)를 받는 거예요.
5. `Connected` 나오면 **Finish**. 연결 이름은 `pill-care (docker)`처럼 바꿔 두면 나중에 구분이 쉬워요.

> DBeaver에 저장한 비밀번호는 내 PC의 DBeaver 설정에만 있고 저장소에는 안 올라가요.

**데이터 확인**
- 왼쪽 트리: `pill-care (docker)` → `Databases` → `pillcare` → `Schemas` → `public` → `Tables` → `hello` 더블클릭 → **Data** 탭에 타이레놀 행이 보여요.
- SQL 편집기: 연결 선택 후 `Ctrl+]` (또는 상단 **SQL** 버튼) → 아래 입력 후 `Ctrl+Enter`(커서 줄 실행)
  ```sql
  select * from hello;
  insert into hello values (2, '판콜');   -- DBeaver는 기본 Auto-Commit이라 바로 반영
  ```
- 다시 psql로 `select * from hello;` 하면 판콜이 보여요. 같은 DB를 두 도구로 보고 있는 거예요.

### 6-2. Redis Insight로 Redis 접속
DBeaver 무료 버전은 Redis를 지원하지 않아서, Redis는 Redis 공식 GUI인 **Redis Insight**(무료)로 봐요.

**설치** (PowerShell 관리자)
```powershell
winget install -e --id Redis.RedisInsight
# ID를 못 찾는다고 나오면: winget search redisinsight 로 확인
```

**연결 만들기**
1. Redis Insight 실행 → 약관·개인정보 화면에서 **분석(Analytics) 수집은 꺼도 돼요** → 동의 후 시작
2. **+ Add Redis database** (또는 Add connection details manually)
3. 입력 (값은 내 `.env` 기준)
   | 항목 | 값 |
   |---|---|
   | Host | `localhost` |
   | Port | `6379` |
   | Database Alias | `pill-care (docker)` |
   | Username | `default` (비워 둬도 됨. `--requirepass`는 default 사용자 비밀번호예요) |
   | Password | `.env`의 `REDIS_PASSWORD` |
4. **Test Connection** → 성공하면 **Add Redis Database**

**키 보기**
- 목록에서 연결 클릭 → **Browser** 화면에 4번에서 넣은 `drug:1` 키가 보여요. 클릭하면 오른쪽에 값(`타이레놀`)과 **TTL**이 나와요(없으면 No limit).
- **+ Key**로 `today:taken` 키를 만들고 TTL에 `30` 입력 → 새로고침하며 줄어들다 사라지는지 보세요.
- 아래쪽 **Workbench**(또는 CLI) 탭에서 `PING`, `GET drug:1` 같은 명령을 바로 칠 수 있어요.

> 참고: 터미널로 빠르게 볼 땐 4번처럼 `docker exec -it pill-redis redis-cli -a 비밀번호 --no-auth-warning`도 그대로 쓸 수 있어요.

### 7. 커밋
```bash
git add compose.yaml .env.example
git status               # .env 가 없어야 함!
git commit -m "chore: PostgreSQL, Redis compose 추가"
git push
```
> 🍴 Fork: Local Changes에서 해당 파일만 Stage → Commit → Push. `.env`가 목록에 없는지 꼭 확인

## 직접 해보기 (1단계 마무리, 자료 보지 않고)
- 컨테이너를 모두 내렸다가 한 줄로 다시 띄우고, `medicine` 테이블(id, name, dose)을 만들어 약 3개를 넣고 조회하기
- Redis에 `today:taken` 키로 값을 넣고 30초 TTL을 걸어 사라지는 것 확인하기

## 체크포인트
- [ ] `docker compose ps`에서 postgres가 healthy
- [ ] DBeaver로 `hello` 테이블 데이터가 보인다
- [ ] Redis Insight에서 `drug:1` 키와 TTL이 보인다
- [ ] down 후 up해도 데이터가 남아 있다
- [ ] GitHub에 `compose.yaml`, `.env.example`만 있고 `.env`는 없다

## 사용 버전과 링크 (2026-12-17, 이 compose 파일로 실제 기동·접속·재시작 확인)
- postgres:18 (확인 시 18.7), redis:8 (확인 시 8.12.2), Docker Compose v2
- Docker Desktop Windows 설치: https://docs.docker.com/desktop/setup/install/windows-install/
- Docker Desktop 라이선스: https://docs.docker.com/subscription/desktop-license/
- WSL 설치: https://learn.microsoft.com/ko-kr/windows/wsl/install
- Compose 파일 문법: https://docs.docker.com/reference/compose-file/
- PostgreSQL 공식 이미지(18 데이터 경로 변경 설명 포함): https://hub.docker.com/_/postgres
- Redis 공식 이미지: https://hub.docker.com/_/redis
- PostgreSQL 18 문서: https://www.postgresql.org/docs/18/
- DBeaver 문서(연결 만들기): https://dbeaver.com/docs/dbeaver/Create-Connection/
- Redis Insight 문서: https://redis.io/docs/latest/develop/tools/insight/
- Redis 명령어: https://redis.io/docs/latest/commands/

## 학습 기록 틀
- **저장 파일**: `docs/study-log/1-setup.md` (1단계 모듈 4개 기록을 이 파일 하나에 순서대로 이어서 써요)
- **파일 안 제목**: `### ④ DB와 Redis` (아래 틀 첫 줄 그대로)
- 파일을 처음 만들 때는 맨 위에 `# 1단계 개발 환경 세팅 학습 기록` 한 줄을 넣어요.
- 커밋 메시지 예: `docs: 1단계 ④ 학습 기록`
- ④는 마지막 모듈이라 `### 1단계 회고`까지 같은 파일에 이어서 써요.
```markdown
### ④ DB와 Redis
- 이미지 / 컨테이너 / 볼륨 차이 (내 말로):
- .env와 .env.example을 나눈 이유:
- 막혔던 점과 해결:

### 1단계 회고
- 잘 된 점:
- 다음 단계에서 신경 쓸 점:
```
