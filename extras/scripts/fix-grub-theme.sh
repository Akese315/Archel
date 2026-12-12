#!/bin/bash
# Répare le theme GRUB starcitizen (Akese315/starcitizen-grub-theme)
set -e

# 1. Copier le theme dans /boot/grub/themes (c'est la que le chargeur Archel lit : prefix (,gpt6)/boot/grub)
cp -r /boot/efi/grub/themes/starcitizen /boot/grub/themes/

# 2. Corriger /etc/default/grub
sed -i 's|^GRUB_THEME=.*|GRUB_THEME="/boot/grub/themes/starcitizen/theme.txt"|' /etc/default/grub
grep '^GRUB_THEME' /etc/default/grub

# 3. Regenerer les grub.cfg (chargeur Archel/GRUB + ESP)
grub-mkconfig -o /boot/grub/grub.cfg
grub-mkconfig -o /boot/efi/grub/grub.cfg

# 4. Verifier que le theme est bien embarque
echo "--- /boot/grub/grub.cfg :"
grep -n "theme" /boot/grub/grub.cfg | head -5
echo "--- /boot/efi/grub/grub.cfg :"
grep -n "theme" /boot/efi/grub/grub.cfg | head -5

echo "OK - redemarre pour voir le theme starcitizen."
