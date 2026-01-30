# IAM 설정 가이드

## 개요: 3가지 IAM 구성

| 구분 | 이름 | Profile | 용도 | 권한 수준 |
|------|------|---------|------|-----------|
| Terraform 실행 | `gptini-terraform` | gptini-admin | 인프라 생성/관리 | 높음 |
| 로컬 개발 | `gptini-dev` | default | Spring Boot 개발 | S3만 |
| EC2 서버 | `gptini-ec2-role` | (자동) | 운영 서버 | S3만 |

---

## 1. Terraform 실행용 IAM User

### 생성 순서

1. AWS 콘솔 → IAM → Users → **Create user**
2. User name: `gptini-terraform`
3. **Attach policies directly** → **Create policy**
4. JSON 탭에서 아래 내용 붙여넣기

### Policy: `gptini-terraform-admin-policy`

```json
{
  "Version": "2012-10-17",
  "Statement": [
    {
      "Sid": "EC2AndVPC",
      "Effect": "Allow",
      "Action": [
        "ec2:*"
      ],
      "Resource": "*"
    },
    {
      "Sid": "RDS",
      "Effect": "Allow",
      "Action": [
        "rds:*"
      ],
      "Resource": "*"
    },
    {
      "Sid": "S3",
      "Effect": "Allow",
      "Action": [
        "s3:*"
      ],
      "Resource": "*"
    },
    {
      "Sid": "CloudFront",
      "Effect": "Allow",
      "Action": [
        "cloudfront:*"
      ],
      "Resource": "*"
    },
    {
      "Sid": "ACM",
      "Effect": "Allow",
      "Action": [
        "acm:*"
      ],
      "Resource": "*"
    },
    {
      "Sid": "IAMGeneral",
      "Effect": "Allow",
      "Action": [
        "iam:CreateRole",
        "iam:DeleteRole",
        "iam:GetRole",
        "iam:ListRoles",
        "iam:AttachRolePolicy",
        "iam:DetachRolePolicy",
        "iam:PutRolePolicy",
        "iam:DeleteRolePolicy",
        "iam:GetRolePolicy",
        "iam:ListRolePolicies",
        "iam:ListAttachedRolePolicies",
        "iam:CreateInstanceProfile",
        "iam:DeleteInstanceProfile",
        "iam:AddRoleToInstanceProfile",
        "iam:RemoveRoleFromInstanceProfile",
        "iam:GetInstanceProfile",
        "iam:ListInstanceProfilesForRole",
        "iam:TagRole",
        "iam:UntagRole"
      ],
      "Resource": "*"
    },
    {
      "Sid": "IAMPassRole",
      "Effect": "Allow",
      "Action": "iam:PassRole",
      "Resource": "*",
      "Condition": {
        "StringEquals": {
          "iam:PassedToService": "ec2.amazonaws.com"
        }
      }
    }
  ]
}
```

### Access Key 발급

1. 생성된 사용자 클릭 → **Security credentials** 탭
2. **Create access key**
3. Use case: **Command Line Interface (CLI)**
4. 체크박스 확인 후 Next
5. **Access Key ID** / **Secret Access Key** 복사

> ⚠️ Secret Access Key는 이 화면에서만 볼 수 있음!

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

### 사용법

```bash
export AWS_PROFILE=gptini-admin
terraform init
terraform plan
terraform apply
```

---

## 2. 로컬 개발용 IAM User

### 생성 순서

1. AWS 콘솔 → IAM → Users → **Create user**
2. User name: `gptini-dev`
3. **Attach policies directly** → **Create policy**
4. JSON 탭에서 아래 내용 붙여넣기

### Policy: `gptini-dev-s3-policy`

```json
{
  "Version": "2012-10-17",
  "Statement": [
    {
      "Sid": "ListBucket",
      "Effect": "Allow",
      "Action": "s3:ListBucket",
      "Resource": "arn:aws:s3:::gptini-attachments"
    },
    {
      "Sid": "ObjectAccess",
      "Effect": "Allow",
      "Action": [
        "s3:GetObject",
        "s3:PutObject",
        "s3:DeleteObject"
      ],
      "Resource": "arn:aws:s3:::gptini-attachments/*"
    }
  ]
}
```

### Access Key 발급

위와 동일하게 발급

### AWS CLI 설정

```bash
# dev profile 설정
aws configure --profile gptini-dev

# default로도 설정 (Spring Boot가 기본으로 사용)
aws configure
```

둘 다 동일한 키 입력:
```
AWS Access Key ID: AKIA... (dev용)
AWS Secret Access Key: ...
Default region: ap-northeast-2
Default output format: json
```

### ~/.aws/credentials 최종 결과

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

---

## 3. EC2 서버용 IAM Role (Terraform 자동 생성)

> 이 Role은 `iam.tf`에서 Terraform으로 생성됨

### Policy: `gptini-ec2-s3-policy`

```json
{
  "Version": "2012-10-17",
  "Statement": [
    {
      "Sid": "ListBucket",
      "Effect": "Allow",
      "Action": "s3:ListBucket",
      "Resource": "arn:aws:s3:::gptini-attachments"
    },
    {
      "Sid": "ObjectAccess",
      "Effect": "Allow",
      "Action": [
        "s3:GetObject",
        "s3:PutObject",
        "s3:DeleteObject"
      ],
      "Resource": "arn:aws:s3:::gptini-attachments/*"
    }
  ]
}
```

> 로컬 dev 정책과 동일. EC2에서는 키 설정 없이 IAM Role로 자동 인증됨.

---

## 4. 설정 확인

### Terraform용 확인

```bash
export AWS_PROFILE=gptini-admin
aws sts get-caller-identity
```

```json
{
    "UserId": "AIDA...",
    "Account": "123456789012",
    "Arn": "arn:aws:iam::123456789012:user/gptini-terraform"
}
```

### 로컬 개발용 확인

```bash
aws s3 ls --profile gptini-dev
# 또는
aws s3 ls  # default profile
```

---

## 5. 요약

| 작업 | Profile | 명령어 |
|------|---------|--------|
| Terraform 실행 | gptini-admin | `export AWS_PROFILE=gptini-admin && terraform apply` |
| 로컬 Spring Boot | default | 그냥 실행 (SDK가 자동으로 ~/.aws/credentials 사용) |
| EC2 Spring Boot | (없음) | IAM Role 자동 적용 |

---

## 6. 체크리스트

- [ ] IAM User 생성: `gptini-terraform`
- [ ] Policy 생성: `gptini-terraform-admin-policy`
- [ ] IAM User 생성: `gptini-dev`
- [ ] Policy 생성: `gptini-dev-s3-policy`
- [ ] `aws configure --profile gptini-admin`
- [ ] `aws configure --profile gptini-dev`
- [ ] `aws configure` (default = gptini-dev)
- [ ] 확인: `aws sts get-caller-identity --profile gptini-admin`
- [ ] 확인: `aws s3 ls --profile gptini-dev`
