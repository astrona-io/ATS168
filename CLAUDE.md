# Writing style for this repo

All study text here (course pages, lab docs, READMEs, comments in YAML and
scripts) is for people learning a technical subject. Many of them are not
native English speakers and have no university degree. This course is for
new starters in Kubernetes: people who know what a container is and can use
a terminal, but have never run a cluster.

## Technical documentation in plain English

This is technical documentation. Say exactly what Kubernetes does, with the
real technical terms, in clear and simple English. Never hide a concept
behind a metaphor, a made-up name or a vague word: the reader must learn the
words they will meet in `kubectl` output, the Kubernetes documentation and
other people's manifests.

Strict guidelines:

1. Use the correct technical term every time (cluster, node, pod, container,
   Deployment, ReplicaSet, Service, namespace, label, selector, controller,
   API server). The first time a term appears in a file, define it in one
   plain sentence that says what it is and what it does. Spell out every
   acronym on first use.
2. No metaphors or analogies in explanations. Not "the brain of the
   cluster", but "the control plane"; not "a recipe", but "a manifest (a YAML
   file that describes an object)".
3. Simple sentences. Target a Flesch-Kincaid Grade Level of 7 or 8 for the
   prose around the terms. Keep sentences short; split long sentences into
   two. No corporate buzzwords.
4. Use short paragraphs (max 3-4 sentences per paragraph).
5. Use the active voice ("the scheduler picks a node for the pod", not "a
   node is picked").

## How this applies to course material

- **Why before how.** Every part opens with the problem an object or a
  command solves and why a beginner meets it, before the first command.
- **One command at a time.** Introduce one command (or one option) per step:
  what it does, the command, its output, then what the output shows. Never
  chain new commands with `&&` in teaching text.
- **Always show the way back.** Whenever a page creates or changes an object,
  show how to undo it or clean it up (`kubectl delete`, `kubectl rollout
  undo`, `helm uninstall`).
- **Say which component does the work.** Say whether the API server, etcd,
  the scheduler, a controller, the kubelet or the container runtime acted.
- **Declarative first.** Teach `kubectl apply -f` with a manifest. Show the
  imperative commands (`kubectl create`, `kubectl run`, `kubectl scale`) as
  quick tools and as a way to generate a manifest with
  `--dry-run=client -o yaml`.
- **Know which file you are in.** A module has a short landing page, a few
  parts and a summary page. The landing page is a map: goals, what to know
  first, the order of the parts, the playground. The real teaching goes in
  the parts. The summary closes the module. A lab has a task, a step-by-step
  solution and a short intro. Keep each file to its job. Do not add
  "Prerequisite: ... Next: ..." navigation lines to pages.
- **Name files in steps of ten.** A section starts with `00-introduction.md`.
  Modules are `module-10`, `module-20`, `module-30`. In a module, the landing
  page is `course-000.md`, the parts are `course-010-<slug>.md`,
  `course-020-<slug>.md`, and the summary is always `course-100-summary.md`.
  Lab folders and lab names keep their own numbers, and question `id`s never
  change.
- **Keep each part short.** One idea per part, about 5 to 8 minutes of
  reading and at most about 8 command blocks.
- **Read like a book, not like a web page.** Open each part with a short
  paragraph on the problem it solves. Link each paragraph to the next with a
  transition sentence. Close with a paragraph that sums up what the reader now
  knows, before `## Common pitfalls`. Write explanations as prose; keep
  bullets for real lists.
- **The module ends with a summary.** The last page of every module is
  `course-100-summary.md` with the title `# Summary`: a few short prose
  paragraphs on what the reader learned, optionally with one short list of key
  facts. It names no parts, modules, sections or chapters, and has no links,
  lab table, quiz or commands. Its last line is
  `<!-- astrona:playground:destroy -->` on its own line.
- **The landing page names its KCNA link.** `course-000.md` has one line
  `**KCNA link:** <curriculum domain> — <competency>` that maps the module to
  the Kubernetes and Cloud Native Associate (KCNA) curriculum. The track
  prepares for the KCNA but has no exam of its own.
- **Every module stands on its own.** Never refer to other sections, modules
  or parts ("as module 3 showed"). If the reader needs a fact from elsewhere,
  state the fact directly in one or two sentences.
- **Write words out in full.** Write "repository", "configuration",
  "administrator", "for example" and "that is", never "repo", "config",
  "admin", "e.g." or "i.e.". Names in code, commands and file paths stay as
  they are.
- **The space theme is only for examples.** Space appears only in the names
  of example workloads and namespaces (`bridge`, `scout`, `shuttle`, `probe`,
  `drifter`, `starfleet`, `outpost`) and in the short scenario that opens a
  lab task. The explanation around an example is plain technical text.
- **Command output.** Output shown on a page comes from a run on the pinned
  kind node image. Names that change on every run (pod name suffixes, ages,
  IP addresses) differ on the reader's screen, and the page says so the first
  time. Never make up output; if you shorten it, say that you did.
- **Keep the page furniture the same.** A `> [!TIP]` box is only for a real,
  reusable tip. Each part ends with a `## Common pitfalls` `> [!WARNING]`
  block for that part only. Draw a picture wherever it explains a flow, an
  order or a state change better than text. Prefer a hand-drawn SVG in the
  module's `images/` folder (`![Diagram: what it shows](images/<name>.svg)`):
  light box fills with dark text so it reads on light and dark pages, real
  names in monospace, a `<title>` and `<desc>`. When an image has a version
  for each theme, name the pair `<name>.light.svg` and `<name>.dark.svg` and
  show it with a `<picture>` element. A dark image without `.dark.` in its
  name is shown on the light theme, so never give a dark drawing a plain
  name.
- **Mermaid without HTML.** One line per box, no `<br/>`, quote every label.
- **Labs come right after the part they practise.** In `astrona.yaml`, put
  each lab (its `question.md` reading, the `lab` entry and its `solution.md`
  reading) right after the reading part it tests.
- **Every course starts with an Introduction** in `sections/intro/` (`id:
  module-intro`, title "Introduction"), with exactly four pages:
  `00-introduction.md`, `10-welcome.md`, `20-get-your-machine-ready.md` and
  `30-how-this-course-is-made.md` (with "About the authors" as one HTML
  `<table>` per author that must match `AUTHORS.md`;
  `scripts/ci/check-authors.py` checks it). The Introduction never says how
  many sections, modules or objectives the course has.
- **No links to other course files.** A course page, the playground guide
  `docs/overview.md`, and a lab's `question.md` and `solution*.md` never link
  to another page or file of the repository.
- **No links to outside sources.** Course pages, labs and playground docs do
  not link to outside websites and have no "References" lists. The one place
  for links is the `resources` field of a lab entry in `astrona.yaml`, and it
  links only to official project documentation (`https://kubernetes.io/docs`,
  `https://kind.sigs.k8s.io`, `https://helm.sh/docs`,
  `https://fluxcd.io/flux`, `https://gateway.envoyproxy.io/docs`). Addresses
  the reader uses in a command (`http://127.0.0.1:8080`) are fine.
- **Foundation back-links are the exception.** The track assumes the learner
  finished the Foundation courses. Each module's `course-000.md` links, in
  "Before you start" (and inline where natural), to the Foundation course that
  first taught an idea the module needs, by repository URL
  (`https://github.com/astrona-io/ATS1xx`), for example
  `[YAML & Config Fundamentals: YAML Syntax](https://github.com/astrona-io/ATS161)`.
  Earlier domains of this track (ATS164–ATS169) may be linked the same way.
- **Files go to the editor first.** When the reader must create or change a
  file, say "Open `scout.yaml` in `nano` and add this:" followed by a plain
  block with only the file content, then the `kubectl` command in its own
  block.

## Labs and playgrounds

Every lab and playground runs on kind (Kubernetes in Docker). The node image
is pinned by digest in `config.yaml` under `runtime.kind.image`
(`kindest/node:v1.35.0@sha256:452d707d…`). A lab that must teach something
kind itself cannot show (installing kind) runs in a QEMU Ubuntu VM instead.

- **Preload every image.** Every container image a bootstrap, a solution or
  a page uses is pinned to a version tag, written with its full registry
  name (`docker.io/library/nginx:1.30.8-alpine`) and listed under
  `runtime.kind.preloadImages`, so no lab pulls from a registry at run time.
  Never put a digest-pinned image in `preloadImages`: the preload cannot
  load it, and the manifests must use the same reference as the preload. Charts and manifests from the internet are pinned
  to a version and checked with `sha256sum -c` before use.
- **Namespaces.** A lab uses namespaces that end with
  `-<course>-<section>-<module>-<lab>` (for example
  `starfleet-164-010-02-01`), named in `testing/requirements.json`.
- **Context guard.** `bootstrap/setup.sh`, `solution/apply.sh`,
  `validate.sh` and `testing/check.py` refuse to run unless the current
  context is the lab's own (`ASTRONA_KUBE_CONTEXT`, otherwise
  `kind-astro-<lab name>`). In a QEMU lab, the guard is the lab name in
  `/etc/astrona-lab`. Never remove a guard.
- **Shared files.** `testing/check.py`, `testing/verify-start.sh`,
  `testing/wait-solved.sh` and the `validation/validate-<outcome>.sh`
  wrappers are copies of `scripts/ci/lab-files/` and identical in every lab.
  `live.py` holds the lab's own checks under `if wants('<id>'):`.
- **One grader per outcome.** `config.yaml` lists `validation.scripts`, one
  per outcome, each with `description` and `points`.
- **`testing.init`.** `testing/verify-start.sh` (every outcome fails at the
  start), then `solution/apply.sh`, then `testing/wait-solved.sh`.
- **Learner files.** A lab may ship files for the learner in `resources/`;
  astrona copies that folder to `~/resources` in the lab terminal.
- **Time and level.** `estimated_duration` is at most 20 minutes.
  `difficulty` is `beginner` (level 1) or `intermediate` (level 2), never
  `advanced`.

### Lab docs: question and solution

A lab folder has no `README.md`. `question.md` and `solution*.md` have no
front matter except the extra solution pages (`solution.explained.md`,
`solution.common-mistakes.md`), which carry `title`, `order` and `summary`.

`question.md` is exam-terse: `# <Title>`, one or two sentences on the
starting state, the task as 2 to 5 numbered points (one per grader outcome),
one line on how you know you are done, and one line of constraints. No hints
and no tour of the tools.

`solution.md` solves the task step by step: `## Step 1: look at the starting
state`, one `## Step N: <what> (check `<outcome>`)` per task, a last step
with `astrona submit --watch` and `astrona submit`, and `## Common pitfalls`
as one `> [!WARNING]` block. Its commands match `solution/apply.sh`.

All or nothing, checked for every lab:

- **Untouched lab fails every check.** Each `if wants('<id>'):` block starts
  with a guard that needs the learner's work.
- **Reference solution passes every check.**
- PR CI (`labs.yml`) runs `astrona test` on every changed lab. Until it has
  run, say a lab was checked by reading, not tested.

## About this repo (ATS168 only)

The course covers **Networking, Configuration And Storage**, worth **25%** of **Kubernetes
Fundamentals**. It is part of **ATP031**, which has no certification exam of
its own: there is no exam code, no `certification` block and no exam scope.
The track maps to the Kubernetes and Cloud Native Associate (KCNA)
curriculum.

Topics out of scope for the whole track, never written here: installing a
cluster with kubeadm, RBAC in depth, NetworkPolicy, operators and custom
resource definitions, and service meshes.

### Reusable question data

Each module has one `sections/section-010/module-N0/quiz.yaml` with 5 to 8
original single-choice questions, and the course ends with
`sections/final-domain-quiz.yaml`. Use the contract in
`scripts/ci/question-bank.schema.json`. Questions have `difficulty` only
(`beginner` or `intermediate`). Register every bank in `astrona.yaml` as a
`type: quiz` entry with `path`, `question_count` and `pass_score`, after the
module summary it checks.

### Review and authoring checks

Course pages and a lab's `question.md`, `solution.md` and `docs/` pages have
no front matter. The repository holds only what the platform and CI read: no
planning, coverage, sources or authoring files.

Check facts against the official Kubernetes documentation
(https://kubernetes.io/docs) and Kubernetes v1.35 itself.

Run the same checks as CI before a pull request:

```sh
python3 -m pip install -r scripts/ci/requirements.txt
python3 scripts/ci/test-course-structure.py
python3 scripts/ci/check-course-structure.py   # registration, module order, lab layout
python3 scripts/ci/test-assessments.py
python3 scripts/ci/check-assessments.py        # quiz banks against the schema
python3 scripts/ci/check-authors.py            # intro page 30 against AUTHORS.md
```

CI boots only the labs and playgrounds a pull request changes
(`scripts/ci/list-environments.sh`).

### Releases

Publishing a GitHub release with a tag such as `v1.2.0` runs
`.github/workflows/release.yml`: it runs the course checks and pushes the
course to `ghcr.io/<owner>/courses/<repo>:<version>`. A version is published
once; to change the content, make a new release.
