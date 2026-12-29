# Wiki Log

## 2026-09-11 — create | Virgo-Core source wiki

Created a repository-local wiki from source revision `166734f0c4ad5169d7140b5177e315118edfa578` using the llm-wiki skill. Existing Git sources serve as the raw layer; source bodies were not duplicated or altered.

Created content pages:
- access-and-secrets.md
- ansible-roles.md
- architecture.md
- known-gaps.md
- provisioning.md
- task-routing.md
- validation-and-safety.md

Created support files: SCHEMA.md, index.md, log.md, raw/source-manifest.json, validate.py.

Scope: source synthesis and navigation. No deployment, secret retrieval, authentication test, CI execution or infrastructure validation. Metrics from the preceding pygount inspection were not substituted for behavior testing.

## 2026-09-11 — lint | Initial structural checks

`python3 wiki/validate.py` returned: 7 content pages; 21 pinned sources; 0 errors. A disposable copied-wiki fixture with an injected nonexistent wikilink was correctly rejected for that link. This demonstrates structural checks, not semantic accuracy or runtime validity. The source checkout remained unchanged outside the new wiki/ directory.

## 2026-12-14 — update | Drop routes to removed Terraform configs

PR #113 deleted `terraform/` because its Triangulum-Prime module source no longer exists (issue #111). task-routing.md lost the "Provision a VM" row and the template root-configuration link, which pointed at deleted files. Pages that cite `terraform/` through pinned revision links are unchanged. The source-drift errors from `wiki/validate.py` remain until the wiki is re-pinned to a newer revision.

## 2026-12-29 — update | Ansible stops relying on controller SSH config

access-and-secrets.md now describes LAN addresses and SSH arguments held in `ansible/inventory/`, in place of `~/.ssh/config.d/` (issue #155). The change edits `ansible/ansible.cfg`, so `wiki/validate.py` reports one more source drift until the wiki is re-pinned.

## 2026-12-29 — update | Drop the removed agent reference folder and research script

architecture.md no longer lists the vendored agent reference folder, or a research helper under `scripts/`. Both were deleted for issue #128. No pinned source changed.

## 2026-12-29 — update | One documentation tree

`documentation/` moved into `docs/`, and dated records moved to `docs/history/` (issue #129). task-routing.md links the index at its new path, and architecture.md lists one tree. Metadata and pinned links keep the old path, because they name the file at the pinned revision.
