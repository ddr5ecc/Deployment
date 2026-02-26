#!/bin/sh
# 20260225
# sshInstall.sh - 設定 SSH key 登入，停用密碼認證
# 請在新機器上執行以下指令
# curl -fSsL https://raw.githubusercontent.com/ddr5ecc/Deployment/refs/heads/main/sshInstall.sh | /bin/sh

set -e

PUBLIC_KEY="ssh-rsa AAAAB3NzaC1yc2EAAAABIwAAAQEAqJGIiCs4+kUAN6ORDb7bz0qHYmvq+W3cmkwW75ZyQ7MOWI77oTjdQTiucdYKyLn9MuyzTy1q+MfC52jrw/9CsWmoN/VDqNwGDC1+UFBJMxhdgSBfolqGyyhx8aWQXA7AmdzO9qidxpvLjEO7P4pkLYyARG43qsHzFrNFn83Qwc/HZ/LIe8N/V/8nN0MhtDkSuRWLNT4wi/6fT0YdOls/2NQuTnKwQSh0MZSW1dGbE8fA1TR/Y9QZIqc7wtgdgOzMAjqSMSMTIQ+JdhgMPs5+P5+PwoGOOMhWEQSJiAQiI6EcObuuR6deQ7qK42skIeLyD+7//2MCcodqkJi1CRsa7Q== tyl@x220"

SSHD_CONFIG="/etc/ssh/sshd_config"
SSH_DIR="$HOME/.ssh"
AUTH_KEYS="$SSH_DIR/authorized_keys"

echo "==> 檢查 sudo 權限..."
if ! sudo -v; then
    echo "錯誤：sudo 權限不正常，請確認使用者已加入 sudo 群組。" >&2
    exit 1
fi
echo "sudo 權限正常。"

echo ""
echo "==> 建立 ~/.ssh 目錄（若不存在）..."
mkdir -p "$SSH_DIR"
chmod 700 "$SSH_DIR"

echo "==> 追加 public key 至 authorized_keys..."
# 避免重複寫入
if grep -qF "$PUBLIC_KEY" "$AUTH_KEYS" 2>/dev/null; then
    echo "此 key 已存在，略過追加。"
else
    echo "$PUBLIC_KEY" >> "$AUTH_KEYS"
    echo "Key 已追加。"
fi
chmod 600 "$AUTH_KEYS"

echo ""
echo "==> 備份 sshd_config..."
sudo cp "$SSHD_CONFIG" "${SSHD_CONFIG}.bak"
echo "備份完成：${SSHD_CONFIG}.bak"

echo ""
echo "==> 修改 sshd_config：停用密碼登入，啟用 key 登入..."

# 設定 PubkeyAuthentication yes
if grep -qE "^#?PubkeyAuthentication" "$SSHD_CONFIG"; then
    sudo sed -i 's/^#\?PubkeyAuthentication.*/PubkeyAuthentication yes/' "$SSHD_CONFIG"
else
    echo "PubkeyAuthentication yes" | sudo tee -a "$SSHD_CONFIG" > /dev/null
fi

# 設定 PasswordAuthentication no
if grep -qE "^#?PasswordAuthentication" "$SSHD_CONFIG"; then
    sudo sed -i 's/^#\?PasswordAuthentication.*/PasswordAuthentication no/' "$SSHD_CONFIG"
else
    echo "PasswordAuthentication no" | sudo tee -a "$SSHD_CONFIG" > /dev/null
fi

# 設定 ChallengeResponseAuthentication no（舊版相容）
if grep -qE "^#?ChallengeResponseAuthentication" "$SSHD_CONFIG"; then
    sudo sed -i 's/^#\?ChallengeResponseAuthentication.*/ChallengeResponseAuthentication no/' "$SSHD_CONFIG"
else
    echo "ChallengeResponseAuthentication no" | sudo tee -a "$SSHD_CONFIG" > /dev/null
fi

echo ""
echo "==> Reload sshd（不中斷現有連線）..."
sudo systemctl reload sshd
echo "sshd reload 完成。"

echo ""
echo "✓ 全部完成！請用新的 key 測試登入，確認無誤後再關閉現有 session。"
