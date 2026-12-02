document.querySelectorAll('[data-folder-committee]').forEach((input) => {
    const form = input.closest('form');
    const folders = form?.querySelector('[data-committee-folder]');
    const suggestions = document.getElementById(input.getAttribute('list'));
    if (!folders || !suggestions) return;
    const update = () => {
        Array.from(folders.options).forEach((option) => {
            if (!option.value) return;
            const count = Number(option.dataset.count);
            option.disabled = count >= 10;
        });
        if (folders.selectedOptions[0]?.disabled) folders.value = '';
    };
    input.addEventListener('input', update);
    update();
});
