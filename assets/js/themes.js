'use strict';
var theme_menu = document.getElementById('theme_menu');
var theme_links = theme_menu.querySelectorAll('a');

const STORAGE_KEY_THEME = 'dark_mode';

theme_links.forEach(function (link) {
    link.addEventListener('click', function (e) {
        e.preventDefault();
        const theme = link.getAttribute('data-theme');
        setTheme(theme);
        helpers.storage.set(STORAGE_KEY_THEME, theme);
        helpers.xhr('GET', '/toggle_theme?redirect=false&theme=' + theme, {}, {});
    });
});

function setTheme(theme) {
    theme_links.forEach(function (link) {
        if (link.getAttribute('data-theme') === theme) {
            document.body.className = link.getAttribute('data-class');
            link.setAttribute('aria-current', 'true');
        } else {
            link.removeAttribute('aria-current');
        }
    });
    const preference = document.querySelector('select#dark_mode');
    if (preference) preference.value = theme;
}

helpers.storage.set(STORAGE_KEY_THEME, theme_menu.querySelector('[aria-current]').getAttribute('data-theme'));

document.addEventListener('click', function (e) {
    if (!theme_menu.contains(e.target)) theme_menu.open = false;
});

theme_menu.addEventListener('keydown', function (e) {
    if (e.key !== 'Escape' || !theme_menu.open) return;
    theme_menu.open = false;
    theme_menu.querySelector('summary').focus();
});

addEventListener('storage', function (e) {
    if (e.key === STORAGE_KEY_THEME)
        setTheme(helpers.storage.get(STORAGE_KEY_THEME) || '');
});
