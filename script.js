const dialog = document.querySelector('#image-dialog');
const dialogImage = document.querySelector('#dialog-image');
const caption = document.querySelector('#dialog-caption');

document.querySelectorAll('[data-image]').forEach(button => {
  button.addEventListener('click', () => {
    dialogImage.src = button.dataset.image;
    dialogImage.alt = button.querySelector('img')?.alt || button.dataset.caption;
    caption.textContent = button.dataset.caption;
    dialog.showModal();
  });
});

document.querySelector('.dialog-close').addEventListener('click', () => dialog.close());
dialog.addEventListener('click', event => {
  if (event.target === dialog) {
    const bounds = dialog.getBoundingClientRect();
    if (event.clientX < bounds.left || event.clientX > bounds.right ||
        event.clientY < bounds.top || event.clientY > bounds.bottom) dialog.close();
  }
});
