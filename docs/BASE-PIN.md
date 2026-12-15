# Base image pin (plan Task 3, audit #5 / PROBLEMS-AND-BUGS #72)

## What is pinned
Both recipes build on Bazzite `stable-45.20261207` (was the moving tag `stable`):

| Recipe | Base | Digest (checked 2026-12-15) |
|---|---|---|
| `recipes/recipe.yml` | `ghcr.io/ublue-os/bazzite:stable-45.20261207` | `sha256:c26449834016a830bd5531fdb96b100d709752b180012d941569bf778593a27f` |
| `recipes/recipe-nvidia.yml` | `ghcr.io/ublue-os/bazzite-nvidia:stable-45.20261207` | `sha256:079ecff1e3abac5002f87c092bba2f68350a9a11725fcaf92aa8a70a49357d38` |

## How this pin was chosen (evidence)
- bluebuild run 49574072141 (commit e67a2f6, lint + both builds + both image tests green) logged that it pulled exactly these two digests for `:stable`.
- On 2026-12-15 the registry lists both digests under the dated tag `stable-45.20261207` (read through the ghcr.io registry API: tag list, then the manifest digest of each of the newest 10 `stable-45.*` tags). So the pin is the base image the last green build used, not a newer one.
- vm-test run 49577662127 (green) tested the image built from that base. Caveat: it tested "the newest build of this branch"; I did not prove that this build is the one from e67a2f6 (a later push may have produced a newer branch tag from the same base digest, `stable` did not move in between).

## Syntax (from the BlueBuild docs via Context7)
Recipe v1 (`$schema: recipe-v1.json`, what these recipes use): `base-image` is the image without a tag, `image-version` is "Base image tag". **A digest cannot go there** (a tag cannot contain `sha256:`). Digest pinning exists only in recipe v2 (`base-image` as one OCI reference with `@sha256:`); moving to v2 is a bigger change and is not done this week. So the pin is a dated tag, and the digest is recorded here and in a comment in each recipe.
Weakness: a registry tag is mutable. Check it any time with the command below; if the digest differs, upstream re-pushed the tag.

## Not verified
- ~~Plasma and kernel versions unknown~~ **Verified** (vm-test run 49661544538, row "base versions"): Plasma/KWin **6.8.4**, kernel **7.3.6-ogc4.1.fc45**, VERSION="45.20261207 (Kinoite)". That is not 6.7.0 or 6.7.1, so the pin stays.
- CI build with the new tag: bluebuild run 49659032492 (head 19818c7) is green on both images, pulled the digests above, output tags still `-45`.

## Trade-off to accept (test-week measure, revisit by 2026-12-23)
This pin is a test-week measure, not the long-term setting. It keeps the base from drifting while the burner PC is measured, but it also **stops Bazzite's security and driver updates**: the daily 06:00 build no longer picks them up by itself. Revisit it the day after burner-PC test day (test day ~2026-12-22, so by **2026-12-23**): bump to a newer tag, or move to a scheduled bump, and do not leave it frozen.

Bump (do it for both recipes in one commit; the static check requires equal pins):
```
NEW=stable-45.YYYYMMDD   # a tag whose digest you checked with the command below
sed -i "s/^image-version: .*/image-version: $NEW/" recipes/recipe.yml recipes/recipe-nvidia.yml
bash tests/check-image-static.sh
```
Then update the digests in the table above and in the comment above `image-version` in each recipe, push, and let the full vm-test run green before the bump goes to `main`.

## Check a digest
```
TOKEN=$(curl -s "https://ghcr.io/token?scope=repository:ublue-os/bazzite:pull&service=ghcr.io" | python3 -c 'import sys,json;print(json.load(sys.stdin)["token"])')
curl -sI -H "Authorization: Bearer $TOKEN" -H 'Accept: application/vnd.oci.image.index.v1+json, application/vnd.oci.image.manifest.v1+json, application/vnd.docker.distribution.manifest.v2+json' \
  https://ghcr.io/v2/ublue-os/bazzite/manifests/stable-45.20261207 | grep -i docker-content-digest
```
(same for `bazzite-nvidia`). `tests/check-image-static.sh` rule 4 enforces: dated tag, same in both recipes.
