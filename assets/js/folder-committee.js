(() => {
    document.querySelectorAll('[data-folder-committee]').forEach((committee) => {
        const folder = committee.closest('form').querySelector('[data-committee-folder]');
        if (!folder) return;
        const update = () => {
            const selectedCabinet = committee.selectedOptions[0]?.dataset.cabinet || '';
            folder.disabled = false;
            folder.querySelectorAll('option[value]:not([value=""])').forEach((option) => {
                const matchesCommittee = option.dataset.committeeCount === '0'
                    || (option.dataset.committeeCount === '1' && option.dataset.committeeId === committee.value)
                    || option.dataset.onlyCurrent === '1';
                option.disabled = (committee.value && !matchesCommittee)
                    || Boolean(selectedCabinet && option.dataset.cabinet !== selectedCabinet);
            });
            folder.querySelectorAll('optgroup[data-cabinet]').forEach((group) => {
                group.hidden = Boolean(selectedCabinet && group.dataset.cabinet !== selectedCabinet);
            });
            if (folder.selectedOptions[0]?.disabled) folder.value = '';
        };
        committee.addEventListener('change', update);
        update();
    });
})();
