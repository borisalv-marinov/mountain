#!/usr/bin/env bash
# Audit items that are closed by a decision rather than a code change keep a test, so the decision cannot be undone by accident
# (docs/AUDIT.md, docs/DECISIONS.md). Static: reads the repository only.
cd "$(dirname "$0")/.." || exit 1
rc=0
ok() { if eval "$1"; then echo "ok: $2"; else echo "FAIL: $2"; rc=1; fi; }

# #3: the only polkit action that a signed-in user may run without a password is "restart into Windows" (sets BootNext only)
pw=$(grep -l '<allow_active>yes</allow_active>' files/system/usr/share/polkit-1/actions/*.policy | xargs -n1 basename | sort | paste -sd' ')
ok '[[ $pw == "org.mountain.windows-boot.policy" ]]' "#3 only the Windows-boot action is passwordless (found: $pw)"
ok 'grep -q "root only sets the one-time boot" files/system/usr/libexec/mountain-windows-boot' "#3 its root part refuses anything but 'go --no-restart' and 'clear'"
ok '! grep -q "reboot\|poweroff" <(sed -n "/^    \"\$efi\" --bootnext/,\$p" files/system/usr/libexec/mountain-windows-boot | grep -v "systemctl reboot")' "#3 the root path never reboots by itself"

# #9: the standing grant covers firewalld read-only info actions only
ids=$(grep -oE 'action\.id === "[^"]+"' files/system/usr/share/polkit-1/rules.d/60-mountain.rules | sed 's/.*"\(.*\)"/\1/' | sort | paste -sd' ')
ok '[[ $ids == "org.fedoraproject.FirewallD1.config.info org.fedoraproject.FirewallD1.info org.freedesktop.systemd1.manage-units" ]]' "#9 the rules file names exactly three actions (found: $ids)"
ok '! grep -q "FirewallD1.*\(set\|add\|remove\|enable\|disable\)" files/system/usr/share/polkit-1/rules.d/60-mountain.rules' "#9 no firewalld change action is granted"

# #5: the base image tag moves on purpose (security updates); the control is: digest recorded per build, tested in a VM before :latest
ok 'grep -q "Record the base image digest" .github/workflows/build.yml' "#5 every build records the base image digest"
ok 'grep -q "needs: \[plan, vm\]" .github/workflows/vm-test.yml' "#5 publishing waits for the VM tests"

# #7: pull-request builds never run with elevated trust: no pull_request_target, no contents:write, the publish job skips PRs
ok '! grep -q "pull_request_target" .github/workflows/*.yml' "#7 no workflow uses pull_request_target (fork PRs get no secrets)"
ok '! grep -qE "contents: *write" .github/workflows/build.yml' "#7 build.yml has no contents:write"
ok 'grep -q "github.event_name != .pull_request." .github/workflows/build.yml' "#7 the post-build job skips pull requests"
exit $rc
