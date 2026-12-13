<script lang="ts">
  import { onMount } from 'svelte'
  import { fixture } from './lib/fixture'
  import Workspace from './lib/Workspace.svelte'
  import Lock from './lib/Lock.svelte'
  import { deviceClass } from './lib/device'
  import { getRecipe, listRecipes, importRecipe, logout, getSetupStatus, ApiError, type RecipeSummary } from './lib/api'
  import type { Recipe } from './lib/types'

  // null = still checking; 'setup'/'login' = show the lock screen; 'ok' = authenticated (or auth disabled).
  let authState: 'checking' | 'setup' | 'login' | 'ok' = $state('checking')

  // ?recipe=<id> loads a real recipe from the API; otherwise this shows the
  // landing page (import box + recipe list).
  let recipe: Recipe = $state(fixture)
  let recipeId: number | undefined = $state(undefined)
  let loadError = $state('')
  let showWorkspace = $state(false)

  let recipes: RecipeSummary[] = $state([])
  let listError = $state('')
  let importUrl = $state('')
  let importing = $state(false)
  let importError = $state('')

  function setRecipeParam(id: number | undefined) {
    const url = new URL(window.location.href)
    if (id) url.searchParams.set('recipe', String(id))
    else url.searchParams.delete('recipe')
    window.history.pushState({}, '', url)
  }

  async function loadLanding() {
    try {
      const res = await listRecipes()
      recipes = res.items
      listError = ''
    } catch (err) {
      listError = err instanceof Error ? err.message : 'Could not load recipes'
    }
  }

  // Unlike loadLanding, this rethrows so callers (the auth check in onMount)
  // can tell a 401 apart from an ordinary fetch failure.
  async function checkSession(): Promise<void> {
    const res = await listRecipes()
    recipes = res.items
    listError = ''
  }

  async function loadRecipe(id: number) {
    try {
      const loaded = await getRecipe(id)
      recipe = loaded
      recipeId = loaded.id
      showWorkspace = true
      loadError = ''
      setRecipeParam(id)
    } catch {
      loadError = `Could not load recipe ${id}; showing the sample recipe instead.`
      recipe = fixture
      recipeId = undefined
      showWorkspace = true
    }
  }

  function goHome() {
    showWorkspace = false
    setRecipeParam(undefined)
    loadLanding()
  }

  async function doLogout() {
    try {
      await logout()
    } catch {
      // best-effort; fall through to showing the lock screen regardless
    }
    authState = 'login'
  }

  async function doImport() {
    if (!importUrl.trim()) return
    importing = true
    importError = ''
    try {
      const saved = await importRecipe(importUrl.trim())
      importUrl = ''
      await loadRecipe(saved.id)
    } catch (err) {
      importError = err instanceof Error ? err.message : 'Import failed'
    } finally {
      importing = false
    }
  }

  onMount(async () => {
    try {
      const status = await getSetupStatus()
      if (status.required) {
        authState = 'setup'
        return
      }
    } catch {
      // Setup-status itself failing (network/5xx) still routes to login below.
    }

    const id = Number(new URLSearchParams(window.location.search).get('recipe'))
    try {
      // listRecipes requires auth; it's the signal for whether the session is valid.
      await checkSession()
    } catch (err) {
      if (err instanceof ApiError && err.status === 401) {
        authState = 'login'
        return
      }
      listError = err instanceof Error ? err.message : 'Could not load recipes'
    }
    authState = 'ok'
    if (Number.isInteger(id) && id > 0) {
      await loadRecipe(id)
    } else {
      showWorkspace = false
    }
  })

  function onAuthenticated() {
    authState = 'ok'
    showWorkspace = false
    loadLanding()
  }
</script>

{#if authState === 'checking'}
  <div class="lock-screen-loading"></div>
{:else if authState === 'setup' || authState === 'login'}
  <Lock mode={authState} onauthenticated={onAuthenticated} />
{:else if showWorkspace}
  <div class="topbar">
    <button onclick={goHome}>&larr; All recipes</button>
    <button onclick={doLogout}>Log out</button>
  </div>
  {#if loadError}
    <div class="load-error">{loadError}</div>
  {/if}
  <Workspace {recipe} {recipeId} deviceClass={$deviceClass} />
{:else}
  <div class="landing">
    <div class="landing-top">
      <h1>🐴 cookarr</h1>
      <button onclick={doLogout}>Log out</button>
    </div>
    <form class="import-box" onsubmit={(e) => { e.preventDefault(); doImport() }}>
      <input
        type="url"
        placeholder="Paste a recipe URL…"
        bind:value={importUrl}
        disabled={importing}
        required
      />
      <button type="submit" disabled={importing}>{importing ? 'Importing…' : 'Import'}</button>
    </form>
    {#if importError}
      <div class="load-error">{importError}</div>
    {/if}

    <h2>Recipes</h2>
    {#if listError}
      <div class="load-error">{listError}</div>
    {:else if recipes.length === 0}
      <p class="empty">No recipes yet — paste a URL above to import one.</p>
    {:else}
      <ul class="recipe-list">
        {#each recipes as r (r.id)}
          <li>
            <button class="recipe-item" onclick={() => loadRecipe(r.id)}>
              <span class="title">{r.title || 'Untitled recipe'}</span>
              {#if r.source_url}<span class="source">{r.source_url}</span>{/if}
            </button>
          </li>
        {/each}
      </ul>
    {/if}
  </div>
{/if}

<style>
  .topbar {
    padding: 0.4rem 0.8rem;
  }
  .load-error {
    padding: 0.4rem 1rem;
    font-size: 0.8rem;
    background: var(--danger, #d4553a);
    color: white;
  }
  .landing {
    max-width: 640px;
    margin: 0 auto;
    padding: 2rem 1.2rem;
    height: 100%;
    overflow: auto;
  }
  .landing h1 {
    margin: 0 0 1.2rem;
  }
  .landing-top {
    display: flex;
    align-items: baseline;
    justify-content: space-between;
    gap: 0.5rem;
  }
  .landing-top h1 {
    margin: 0;
  }
  .lock-screen-loading {
    height: 100%;
  }
  .import-box {
    display: flex;
    gap: 0.5rem;
    margin-bottom: 1.5rem;
  }
  .import-box input {
    flex: 1;
    padding: 0.5rem 0.8rem;
    border-radius: 999px;
    border: 1px solid var(--border);
    background: var(--surface);
    color: var(--text);
    font: inherit;
  }
  .recipe-list {
    list-style: none;
    margin: 0;
    padding: 0;
    display: flex;
    flex-direction: column;
    gap: 0.4rem;
  }
  .recipe-item {
    width: 100%;
    text-align: left;
    display: flex;
    flex-direction: column;
    gap: 0.1rem;
    border-radius: var(--radius-sm);
    padding: 0.6rem 0.9rem;
  }
  .recipe-item .title {
    font-weight: 600;
  }
  .recipe-item .source {
    font-size: 0.75rem;
    color: var(--text-dim);
  }
  .empty {
    color: var(--text-dim);
  }
</style>
