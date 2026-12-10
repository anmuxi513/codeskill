(function () {
  'use strict';

  if (location.hash === '#embed') document.body.classList.add('embed');

  var phone = document.querySelector('.phone');
  var toggle = document.getElementById('toggle');
  if (toggle && phone) {
    toggle.addEventListener('click', function () {
      var on = phone.classList.toggle('annotate');
      toggle.setAttribute('aria-pressed', String(on));
      toggle.textContent = on ? '问题标注：开' : '问题标注：关';
    });
  }

  function flash(id) {
    var nodes = document.querySelectorAll('[data-issue="' + id + '"]');
    if (!nodes.length) return;
    nodes.forEach(function (n) { n.classList.add('is-hot'); });
    setTimeout(function () {
      nodes.forEach(function (n) { n.classList.remove('is-hot'); });
    }, 1600);
  }

  document.querySelectorAll('.issues li').forEach(function (li) {
    li.addEventListener('click', function () { flash(li.getAttribute('data-issue')); });
    li.addEventListener('mouseenter', function () { flash(li.getAttribute('data-issue')); });
  });
})();
