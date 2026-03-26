const fs = require('node:fs');
const path = require('node:path');

function getSqlBlock(sql, tableName) {
  const pattern = new RegExp(
    `insert into public\\.${tableName} \\([^;]+?\\)\\s*values\\s*([\\s\\S]*?)\\s*on conflict`,
    'i',
  );
  const match = sql.match(pattern);

  if (!match) {
    throw new Error(`Could not find insert block for ${tableName}.`);
  }

  return match[1];
}

function parseTrickSlugs(sql) {
  const block = getSqlBlock(sql, 'tricks');
  return [
    ...block.matchAll(
      /\(\(select id from public\.sports where slug = 'trampoline'\),\s*'[^']+',\s*'([^']+)',\s*'[^']+',\s*\d,\s*'[^']+'\)/g,
    ),
  ].map((match) => match[1]);
}

function parseEdges(sql) {
  const block = getSqlBlock(sql, 'trick_prereqs');
  return [...block.matchAll(/slug = '([^']+)'\)\s*,\s*\(select id from public\.tricks where slug = '([^']+)'\)/g)].map(
    (match) => ({ trickSlug: match[1], prereqSlug: match[2] }),
  );
}

function findCycles(trickSlugs, edges) {
  const adjacency = new Map(trickSlugs.map((slug) => [slug, []]));

  for (const edge of edges) {
    adjacency.get(edge.prereqSlug)?.push(edge.trickSlug);
  }

  const visiting = new Set();
  const visited = new Set();
  const cycleNodes = new Set();

  function dfs(node) {
    if (visiting.has(node)) {
      cycleNodes.add(node);
      return true;
    }

    if (visited.has(node)) {
      return false;
    }

    visiting.add(node);

    for (const next of adjacency.get(node) ?? []) {
      if (dfs(next)) {
        cycleNodes.add(node);
        visiting.delete(node);
        visited.add(node);
        return true;
      }
    }

    visiting.delete(node);
    visited.add(node);
    return false;
  }

  for (const slug of trickSlugs) {
    dfs(slug);
  }

  return [...cycleNodes];
}

function validateSeedDag(seedPath) {
  const resolvedPath = path.resolve(seedPath);
  const sql = fs.readFileSync(resolvedPath, 'utf8');
  const trickSlugs = parseTrickSlugs(sql);
  const edges = parseEdges(sql);
  const errors = [];

  for (const edge of edges) {
    if (!trickSlugs.includes(edge.trickSlug)) {
      errors.push(`Unknown trick slug in edge: ${edge.trickSlug}`);
    }

    if (!trickSlugs.includes(edge.prereqSlug)) {
      errors.push(`Unknown prereq slug in edge: ${edge.prereqSlug}`);
    }
  }

  const cycleNodes = findCycles(trickSlugs, edges);

  return {
    trickCount: trickSlugs.length,
    edgeCount: edges.length,
    hasCycle: cycleNodes.length > 0,
    cycleNodes,
    errors,
  };
}

module.exports = {
  validateSeedDag,
};

if (require.main === module) {
  const targetPath = process.argv[2];

  if (!targetPath) {
    console.error('Usage: node scripts/validate-seed-dag.mjs <seed-file>');
    process.exit(1);
  }

  const result = validateSeedDag(targetPath);

  if (result.hasCycle || result.errors.length > 0) {
    console.error(JSON.stringify(result, null, 2));
    process.exit(1);
  }

  console.log(JSON.stringify(result, null, 2));
}
