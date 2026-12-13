import { execFileSync } from 'node:child_process';
import { appendFileSync, mkdtempSync, readFileSync, rmSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { join } from 'node:path';
import semanticRelease from 'semantic-release';

const { GITHUB_ACTIONS, GITHUB_REF, GITHUB_SHA, GITHUB_REPOSITORY, GITHUB_OUTPUT, GH_TOKEN } = process.env;
const repositoryUrl = `https://github.com/${GITHUB_REPOSITORY || 'executor-cli/executor'}.git`;
const options = {
  repositoryUrl,
  branches: ['main'],
  tagFormat: '${version}',
  plugins: [
    ['@semantic-release/commit-analyzer', { preset: 'conventionalcommits' }],
    ['@semantic-release/release-notes-generator', { preset: 'conventionalcommits' }],
  ],
};

const git = (...args) => execFileSync('git', args, { encoding: 'utf8' }).trim();

// semantic-release checks push access even during dry runs. Redirect that check and all
// fetches to an isolated local clone while retaining GitHub URLs in generated notes.
async function preview() {
  const cwd = mkdtempSync(join(tmpdir(), 'executor-preview-'));
  try {
    git('clone', '--quiet', '--shared', '--no-checkout', '.', cwd);
    git('-C', cwd, 'update-ref', 'refs/heads/main', 'HEAD');
    git('-C', cwd, 'symbolic-ref', 'HEAD', 'refs/heads/main');
    git('-C', cwd, 'config', `url.${cwd}.insteadOf`, repositoryUrl);
    return await semanticRelease({ ...options, dryRun: true }, { cwd, env: { ...process.env } });
  } finally {
    rmSync(cwd, { recursive: true, force: true });
  }
}

async function publish() {
  if (GITHUB_ACTIONS !== 'true' || GITHUB_REF !== 'refs/heads/main' || git('rev-parse', 'HEAD') !== GITHUB_SHA ||
      !GITHUB_REPOSITORY || !GITHUB_OUTPUT || !GH_TOKEN) {
    throw new Error('Publishing requires the selected main commit and RELEASE_TOKEN in GitHub Actions.');
  }

  execFileSync('gh', ['auth', 'setup-git']);
  if (git('ls-remote', 'origin', 'refs/heads/main').split('\t')[0] !== GITHUB_SHA) {
    throw new Error('main moved after dispatch. Dispatch again.');
  }

  const versionFile = 'Sources/executor/Version/Version.swift';
  const published = await semanticRelease({
    ...options,
    dryRun: false,
    plugins: [
      ...options.plugins,
      '@semantic-release/changelog',
      {
        prepare(_, { lastRelease, nextRelease }) {
          if (nextRelease.gitHead !== GITHUB_SHA) throw new Error('Unexpected release base.');
          execFileSync('bash', [
            '.github/scripts/bumpversion.sh', lastRelease.version, nextRelease.version, nextRelease.type,
          ], { stdio: 'inherit' });
          const swift = readFileSync(versionFile, 'utf8');
          if (!swift.includes(`static let version = "${nextRelease.version}"`)) {
            throw new Error('Version.swift does not match the release.');
          }
        },
      },
      ['@semantic-release/git', {
        assets: ['README.md', 'CHANGELOG.md', versionFile],
        message: 'chore(release): ${nextRelease.version} [skip ci]',
      }],
      ['@semantic-release/github', { successCommentCondition: false, failCommentCondition: false, releasedLabels: false }],
    ],
  });
  if (!published?.nextRelease) return;

  // The git plugin creates a new main commit. Package that exact commit, not the dispatch SHA.
  const tag = published.nextRelease.gitTag;
  const sha = git('rev-parse', `refs/tags/${tag}^{commit}`);
  if (sha !== git('rev-parse', 'HEAD')) throw new Error('Release tag does not match HEAD.');
  appendFileSync(GITHUB_OUTPUT, `tag=${tag}\nsha=${sha}\n`);
}

if (process.argv[2] === '--dry-run') await preview();
else if (process.argv[2] === '--publish') await publish();
else throw new Error('Expected --dry-run or --publish.');
