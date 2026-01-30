# gptini-infra TODO

## 의존성 다이어그램

```
[VPC/Subnet] ─────┬──────────────────────────────────┐
                  │                                  │
                  ▼                                  ▼
           [Security Groups]                   [DB Subnet Group]
                  │                                  │
        ┌─────────┴─────────┐                        │
        ▼                   ▼                        ▼
   [IAM Role]          [S3 Buckets]              [RDS] ◀── 급함
        │                   │
        ▼                   │
   [EC2] ◀── 급함           │
        │                   │
        └───────┬───────────┘
                ▼
         [CloudFront + ACM] ◀── 나중에
                │
                ▼
         [DNS 설정 (호스팅케이알)]
```

---

## Phase 1: 사전 준비 (AWS 콘솔)

- [ ] **1.1** AWS CLI 설치 및 credentials 설정
  ```bash
  aws configure
  # Access Key ID, Secret Access Key, Region (ap-northeast-2)
  ```

- [ ] **1.2** EC2 Key Pair 생성
  - AWS 콘솔 → EC2 → Key Pairs → Create key pair
  - 이름: `gptini-keypair`
  - .pem 파일 안전하게 보관

- [ ] **1.3** terraform.tfvars 생성
  ```bash
  cp terraform.tfvars.example terraform.tfvars
  # ec2_key_name, db_password 입력
  ```

---

## Phase 2: 핵심 인프라 (급함)

### 2.1 Terraform 초기화
- [ ] `terraform init` 실행
- [ ] `terraform validate` 로 문법 검증

### 2.2 VPC + Networking (의존성: 없음)
- [ ] VPC, Subnet, IGW, Route Table 생성 확인
- 다른 모든 리소스가 이걸 참조함

### 2.3 S3 Buckets (의존성: 없음)
- [ ] `gptini-attachments` - 첨부파일용
- [ ] `gptini-frontend` - 프론트엔드 정적 호스팅용
- EC2 IAM Role이 attachments 버킷 참조

### 2.4 RDS MySQL (의존성: VPC, Subnet, Security Group)
- [ ] DB Subnet Group 생성
- [ ] RDS 인스턴스 생성
- [ ] 엔드포인트 확인 후 백엔드 설정에 반영

### 2.5 EC2 (의존성: VPC, Subnet, Security Group, IAM, S3)
- [ ] EC2 인스턴스 생성
- [ ] Elastic IP 할당
- [ ] SSH 접속 테스트: `ssh -i gptini-keypair.pem ec2-user@<IP>`
- [ ] Docker, Nginx 설치 확인

---

## Phase 3: 첫 배포 (Phase 2 완료 후)

### 3.1 백엔드 배포
- [ ] Spring Boot Dockerfile 작성
- [ ] EC2에서 Docker 이미지 빌드/실행
- [ ] RDS 연결 테스트
- [ ] S3 연결 테스트 (Presigned URL)

### 3.2 EC2 Nginx 설정
- [ ] api.gptini.org → localhost:8080 리버스 프록시
- [ ] certbot으로 SSL 발급

### 3.3 호스팅케이알 DNS (임시)
- [ ] A 레코드: `api` → EC2 Elastic IP
- 프론트는 아직 CloudFront 안 쓰고 로컬에서 테스트

---

## Phase 4: 프론트엔드 + CDN (나중에)

### 4.1 CloudFront + ACM
- [ ] ACM 인증서 생성 (DNS 검증)
- [ ] 호스팅케이알에 CNAME 검증 레코드 추가
- [ ] 인증서 발급 완료 대기 (최대 30분)
- [ ] CloudFront 배포

### 4.2 DNS 최종 설정
- [ ] `www` → CloudFront
- [ ] `@` (루트) → CloudFront
- [ ] `api` → EC2 Elastic IP

### 4.3 프론트엔드 배포
- [ ] React 빌드
- [ ] S3에 업로드
- [ ] CloudFront 캐시 무효화

---

## Phase 5: CI/CD (선택)

- [ ] GitHub Actions - 백엔드 CI/CD
- [ ] GitHub Actions - 프론트엔드 CI/CD
- [ ] GitHub Actions - CLI npm publish

---

## 실행 명령어 요약

```bash
# 1. 초기화
cd gptini-infra
terraform init

# 2. 미리보기
terraform plan

# 3. 적용 (전체)
terraform apply

# 4. 특정 리소스만 먼저 적용하고 싶으면
terraform apply -target=aws_vpc.main
terraform apply -target=aws_s3_bucket.attachments
terraform apply -target=aws_db_instance.mysql
terraform apply -target=aws_instance.api

# 5. 출력값 확인
terraform output ec2_public_ip
terraform output rds_endpoint
terraform output dns_configuration
```

---

## 예상 비용 (월)

| 리소스 | 스펙 | 프리티어 | 유료 |
|--------|------|----------|------|
| EC2 | t3.micro | 무료 | ~$10 |
| RDS | db.t3.micro | 무료 | ~$15 |
| S3 | 소량 | 무료 | ~$1 |
| CloudFront | 소량 | 무료 | ~$1 |
| **합계** | | **무료** | **~$27** |
