# AWS 자격증명 가이드

## 개요: 3가지 IAM이 필요함

| 용도 | 타입 | 어디서 사용 | 권한 수준 |
|------|------|-------------|-----------|
| Terraform 실행 | IAM User | 내 PC (terraform apply) | 높음 (인프라 생성) |
| 로컬 개발 | IAM User | 내 PC (Spring Boot 개발) | 낮음 (S3만) |
| EC2 서버 | IAM Role | EC2 인스턴스 | 낮음 (S3만) |

```
┌─────────────────────────────────────────────────────────────┐
│                        내 PC                                │
│  ┌─────────────────┐     ┌─────────────────┐               │
│  │   Terraform     │     │  Spring Boot    │               │
│  │                 │     │  (로컬 개발)     │               │
│  │  profile:       │     │  profile:       │               │
│  │  gptini-admin   │     │  gptini-dev     │               │
│  └────────┬────────┘     └────────┬────────┘               │
└───────────┼────────────────────────┼────────────────────────┘
            │                        │
            ▼                        ▼
     [인프라 생성]              [S3 접근]
     VPC, EC2, RDS...          파일 업/다운로드

┌─────────────────────────────────────────────────────────────┐
│                      EC2 서버                               │
│  ┌─────────────────┐                                       │
│  │  Spring Boot    │                                       │
│  │  (운영)         │                                       │
│  │                 │                                       │
│  │  IAM Role 자동  │ ← 키 없음! Instance Profile 사용      │
│  └────────┬────────┘                                       │
└───────────┼─────────────────────────────────────────────────┘
            │
            ▼
       [S3 접근]
```

---

## 1. Terraform용 IAM User (인프라 관리)

### 생성

- User name: `gptini-terraform`
- 정책: `IAM_SETUP.md` 참고 (또는 AdministratorAccess)

### AWS CLI 설정

```bash
aws configure --profile gptini-admin
```

```
AWS Access Key ID: AKIA...
AWS Secret Access Key: ...
Default region: ap-northeast-2
Default output format: json
```

### 사용

```bash
# Terraform 실행 시
export AWS_PROFILE=gptini-admin
terraform plan
terraform apply
```

또는 `terraform.tfvars`에:
```hcl
# provider에서 profile 지정
provider "aws" {
  profile = "gptini-admin"
  region  = "ap-northeast-2"
}
```

---

## 2. 로컬 개발용 IAM User (S3만)

### 생성

IAM → Users → Create user → `gptini-dev`

### 권한 (최소 권한)

```json
{
  "Version": "2012-10-17",
  "Statement": [
    {
      "Sid": "S3Access",
      "Effect": "Allow",
      "Action": [
        "s3:GetObject",
        "s3:PutObject",
        "s3:DeleteObject",
        "s3:ListBucket"
      ],
      "Resource": [
        "arn:aws:s3:::gptini-attachments",
        "arn:aws:s3:::gptini-attachments/*"
      ]
    }
  ]
}
```

정책 이름: `gptini-dev-s3-policy`

### AWS CLI 설정

```bash
aws configure --profile gptini-dev
```

```
AWS Access Key ID: AKIA... (dev용 별도 키)
AWS Secret Access Key: ...
Default region: ap-northeast-2
Default output format: json
```

### ~/.aws/credentials 결과

```ini
[gptini-admin]
aws_access_key_id = AKIA...admin용
aws_secret_access_key = ...

[gptini-dev]
aws_access_key_id = AKIA...dev용
aws_secret_access_key = ...

[default]
aws_access_key_id = AKIA...dev용
aws_secret_access_key = ...
```

> `default`는 gptini-dev와 동일하게 설정 (Spring Boot가 기본으로 사용)

---

## 3. EC2용 IAM Role (Terraform으로 자동 생성)

`iam.tf`에서 생성되는 리소스:

- Role: `gptini-ec2-role`
- Policy: S3 attachments 버킷 접근
- Instance Profile: `gptini-ec2-profile`

**EC2에서는 키 설정 필요 없음!**

AWS SDK가 자동으로 Instance Metadata Service(IMDS)에서 자격증명 가져옴.

---

## 4. Spring Boot 설정

### application.yml (공통)

```yaml
cloud:
  aws:
    region:
      static: ap-northeast-2
    stack:
      auto: false
    s3:
      bucket: gptini-attachments
```

**키 설정 없음!** AWS SDK가 알아서 찾음:
- 로컬 → `~/.aws/credentials`의 default profile
- EC2 → IAM Role

### application-local.yml (로컬 개발용, 선택사항)

```yaml
# 특정 profile 지정하고 싶으면
cloud:
  aws:
    credentials:
      profile-name: gptini-dev
```

---

## 5. Default Credentials Provider Chain

AWS SDK가 자격증명을 찾는 순서:

```
1. 환경변수
   AWS_ACCESS_KEY_ID
   AWS_SECRET_ACCESS_KEY
        ↓ 없으면
2. Java System Properties
   aws.accessKeyId
   aws.secretKey
        ↓ 없으면
3. 로컬 credentials 파일
   ~/.aws/credentials (default profile)
        ↓ 없으면
4. EC2 Instance Metadata
   http://169.254.169.254/...
        ↓ 없으면
5. 에러
```

**결론: 코드에 키 하드코딩 절대 금지!**

---

## 6. 실전 워크플로우

### 로컬 개발 시

```bash
# 1. dev profile 설정 확인
aws s3 ls --profile gptini-dev

# 2. Spring Boot 실행
./gradlew bootRun
# 또는
mvn spring-boot:run

# SDK가 자동으로 ~/.aws/credentials 사용
```

### Terraform 실행 시

```bash
# 1. admin profile로 전환
export AWS_PROFILE=gptini-admin

# 2. Terraform 실행
cd gptini-infra
terraform plan
terraform apply
```

### EC2 배포 시

```bash
# EC2에 SSH 접속
ssh -i gptini-keypair.pem ec2-user@<IP>

# Docker로 Spring Boot 실행
docker run -d gptini-backend

# 키 설정? 필요 없음. IAM Role이 알아서 함.
```

---

## 7. 요약: 누가 어떤 키를 쓰나

| 상황 | Profile | 권한 |
|------|---------|------|
| `terraform apply` | gptini-admin | 인프라 전체 |
| 로컬에서 Spring Boot | gptini-dev (default) | S3만 |
| EC2에서 Spring Boot | (키 없음) IAM Role | S3만 |

---

## 8. 체크리스트

- [ ] IAM User 생성: `gptini-terraform` (admin)
- [ ] IAM User 생성: `gptini-dev` (S3 only)
- [ ] `aws configure --profile gptini-admin`
- [ ] `aws configure --profile gptini-dev`
- [ ] `~/.aws/credentials`에 default = gptini-dev 설정
- [ ] 테스트: `aws s3 ls --profile gptini-dev`
- [ ] Spring Boot에서 S3 연동 테스트
