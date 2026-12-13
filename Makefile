# linux-deep-dive 实验机生命周期管理
# 用法：make help

REGION      ?= us-east-1
SSH_KEY     ?= $(HOME)/.ssh/id_ed25519
SSH_USER    := ubuntu
TF          := terraform -chdir=infra
KNOWN_HOSTS := $(CURDIR)/.ssh_known_hosts
SSH_OPTS    := -i $(SSH_KEY) -o StrictHostKeyChecking=accept-new -o UserKnownHostsFile=$(KNOWN_HOSTS)
TF_VARS      = -var region=$(REGION) -var ssh_public_key_path=$(SSH_KEY).pub -var my_ip=$(MY_IP)

# 延迟求值：只有用到时才去查询 IP
MY_IP        = $(shell curl -fsS https://checkip.amazonaws.com | tr -d '[:space:]')
HOST         = $(shell $(TF) output -raw public_ip 2>/dev/null)

.PHONY: help init up wait ssh sync down status myip plan fmt validate

help: ## 显示帮助
	@grep -E '^[a-zA-Z_-]+:.*?## ' $(MAKEFILE_LIST) | awk 'BEGIN{FS=":.*?## "}{printf "  \033[36m%-10s\033[0m %s\n", $$1, $$2}'

init: ## terraform init（首次使用）
	$(TF) init -upgrade

plan: ## 预览将要创建/修改的资源
	$(TF) plan $(TF_VARS)

up: ## 创建（或更新）实验机
	@test -d infra/.terraform || $(TF) init
	$(TF) apply -auto-approve $(TF_VARS)
	@rm -f $(KNOWN_HOSTS)
	@echo ""
	@echo "实验机已创建。cloud-init 正在后台安装工具（约 3-5 分钟），运行 'make wait' 等它完成，然后 'make ssh'。"

wait: ## 等待 cloud-init 安装完成
	@echo "等待 SSH 就绪..."
	@until ssh $(SSH_OPTS) -o ConnectTimeout=5 -o BatchMode=yes $(SSH_USER)@$(HOST) true 2>/dev/null; do sleep 5; done
	ssh $(SSH_OPTS) $(SSH_USER)@$(HOST) 'cloud-init status --wait; test -f /var/lib/linux-deep-dive-ready && echo "✅ 环境就绪" || echo "❌ 初始化失败，查看 /var/log/cloud-init-output.log"'

ssh: ## 登录实验机
	ssh $(SSH_OPTS) $(SSH_USER)@$(HOST)

sync: ## 把 modules/ 同步到实验机 ~/linux-deep-dive/
	rsync -az --delete -e "ssh $(SSH_OPTS)" modules/ $(SSH_USER)@$(HOST):~/linux-deep-dive/

myip: up ## 本机 IP 变了之后更新安全组（等同于 make up）

down: ## 销毁全部资源（停止计费）
	$(TF) destroy -auto-approve $(TF_VARS)
	@rm -f $(KNOWN_HOSTS)

status: ## 查看本项目是否有未销毁的实例
	@aws ec2 describe-instances --region $(REGION) \
	  --filters Name=tag:Project,Values=linux-deep-dive Name=instance-state-name,Values=pending,running,stopping,stopped \
	  --query 'Reservations[].Instances[].[InstanceId,InstanceType,State.Name,PublicIpAddress,LaunchTime]' \
	  --output table
	@echo "(表格为空 = 没有实例在计费)"

fmt: ## 格式化 Terraform
	$(TF) fmt

validate: ## 校验 Terraform
	$(TF) fmt -check && $(TF) validate
