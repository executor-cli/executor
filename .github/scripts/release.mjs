import { execFileSync } from 'node:child_process';
import { appendFileSync, mkdtempSync, readFileSync, rmSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { join } from 'node:path';
import { prepare as prepareChangelog } from '@semantic-release/changelog';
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
    throw new Error('Publishing requires a tested main commit and RELEASE_TOKEN in GitHub Actions.');
  }

  const result = await preview();
  if (!result?.nextRelease) return;
  const { lastRelease, nextRelease } = result;
  const { version, type, gitHead } = nextRelease;
  execFileSync('gh', ['auth', 'setup-git']);
  if (gitHead !== GITHUB_SHA || git('ls-remote', 'origin', 'refs/heads/main').split('\t')[0] !== GITHUB_SHA) {
    throw new Error('main moved during testing. Dispatch again.');
  }

  const swift = readFileSync('Sources/executor/Version/Version.swift', 'utf8');
  const current = swift.match(/^ *static let version = "([^"]+)"/m)?.[1];
  if (current === lastRelease.version) {
    execFileSync('bash', ['.github/scripts/bumpversion.sh', current, version, type], { stdio: 'inherit' });
    await prepareChangelog({}, { cwd: process.cwd(), nextRelease, logger: console });
    execFileSync('bash', ['.github/scripts/release-pr.sh', version], { stdio: 'inherit' });
    return;
  }

  const changelog = readFileSync('CHANGELOG.md', 'utf8');
  const heading = changelog.match(/^#+ \[([^\]]+)\]\(/)?.[1];
  if (current !== version || heading !== version) {
    throw new Error(`The reviewed version and changelog must match ${version}.`);
  }

  const published = await semanticRelease({
    ...options,
    dryRun: false,
    plugins: [
      ...options.plugins,
      {
        verifyRelease(_, context) {
          if (context.nextRelease.version !== version || context.nextRelease.gitHead !== GITHUB_SHA) {
            throw new Error('The release changed after preview. Dispatch again.');
          }
        },
      },
      ['@semantic-release/github', { successCommentCondition: false, failCommentCondition: false, releasedLabels: false }],
    ],
  });
  if (!published?.nextRelease) throw new Error('Release was not published.');
  appendFileSync(GITHUB_OUTPUT, `tag=${published.nextRelease.gitTag}\n`);
}

if (process.argv[2] === '--dry-run') await preview();
else if (process.argv[2] === '--publish') await publish();
else throw new Error('Expected --dry-run or --publish.');
