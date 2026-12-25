document.addEventListener('click', async (event) => {
  const button = event.target.closest('[data-copy]');
  if (!button) return;
  const input = button.parentElement.querySelector('input');
  input.select();
  try {
    // Bez https prehliadač schránku nedá, vtedy ostane text aspoň označený.
    await navigator.clipboard.writeText(input.value);
    button.textContent = 'Skopírované';
  } catch {
    button.textContent = 'Stlačte Ctrl+C';
  }
});
