<script lang="ts">
  // Shown before the app mounts when there's no valid session: either the
  // one-time owner setup (no owner exists yet) or a plain login form.
  import { setupOwner, login, ApiError } from './api'

  let { mode, onauthenticated }: { mode: 'setup' | 'login'; onauthenticated: () => void } = $props()

  let username = $state('')
  let password = $state('')
  let confirm = $state('')
  let busy = $state(false)
  let error = $state('')

  async function submit(e: SubmitEvent) {
    e.preventDefault()
    error = ''
    if (mode === 'setup' && password !== confirm) {
      error = 'Passwords do not match.'
      return
    }
    if (mode === 'setup' && password.length < 8) {
      error = 'Password must be at least 8 characters.'
      return
    }
    busy = true
    try {
      if (mode === 'setup') {
        await setupOwner(username.trim(), password)
      } else {
        await login(username.trim(), password)
      }
      onauthenticated()
    } catch (err) {
      error = err instanceof ApiError ? err.message : 'Something went wrong.'
    } finally {
      busy = false
    }
  }
</script>

<div class="lock-screen">
  <form class="lock-card" onsubmit={submit}>
    <h1>🐴 cookarr</h1>
    <p class="subtitle">
      {mode === 'setup' ? 'Set an owner username and password to secure this instance.' : 'Sign in to continue.'}
    </p>

    <label>
      Username
      <!-- svelte-ignore a11y_autofocus -->
      <input type="text" bind:value={username} autocomplete="username" required autofocus disabled={busy} />
    </label>

    <label>
      Password
      <input
        type="password"
        bind:value={password}
        autocomplete={mode === 'setup' ? 'new-password' : 'current-password'}
        minlength={mode === 'setup' ? 8 : undefined}
        required
        disabled={busy}
      />
    </label>

    {#if mode === 'setup'}
      <label>
        Confirm password
        <input type="password" bind:value={confirm} autocomplete="new-password" required disabled={busy} />
      </label>
    {/if}

    {#if error}
      <div class="lock-error">{error}</div>
    {/if}

    <button type="submit" disabled={busy}>
      {busy ? 'Please wait…' : mode === 'setup' ? 'Create owner account' : 'Sign in'}
    </button>
  </form>
</div>

<style>
  .lock-screen {
    height: 100%;
    display: grid;
    place-items: center;
    padding: 1rem;
  }
  .lock-card {
    width: 100%;
    max-width: 360px;
    display: flex;
    flex-direction: column;
    gap: 0.9rem;
    background: var(--surface);
    border: 1px solid var(--border);
    border-radius: var(--radius);
    padding: 1.6rem;
  }
  .lock-card h1 {
    margin: 0;
    text-align: center;
  }
  .subtitle {
    margin: 0 0 0.3rem;
    color: var(--text-dim);
    font-size: 0.85rem;
    text-align: center;
  }
  label {
    display: flex;
    flex-direction: column;
    gap: 0.3rem;
    font-size: 0.8rem;
    color: var(--text-dim);
  }
  input {
    padding: 0.5rem 0.8rem;
    border-radius: var(--radius-sm);
    border: 1px solid var(--border);
    background: var(--surface-2);
    color: var(--text);
    font: inherit;
  }
  button[type='submit'] {
    margin-top: 0.3rem;
    background: var(--accent);
    color: var(--on-accent);
    border: none;
    font-weight: 700;
    padding: 0.55rem 0.9rem;
  }
  button[type='submit']:hover {
    border: none;
    filter: brightness(1.05);
  }
  .lock-error {
    font-size: 0.8rem;
    color: var(--danger);
  }
</style>
