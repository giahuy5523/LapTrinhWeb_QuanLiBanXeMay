(function () {
    'use strict';
    var button = document.querySelector('.menu-toggle'), menu = document.getElementById('main-menu');
    var mainVehicleImage = document.getElementById('vehicle-main-image');
    var branchFormVariant = document.getElementById('detail-branch-variant');
    var detailBranch = document.getElementById('detail-branch');
    var detailLoginLink = document.getElementById('detail-login-link');
    var colorChoices = document.querySelectorAll('input[data-vehicle-color]');
    var thumbnails = document.querySelectorAll('.vehicle-gallery-thumb');
    function updateLoginReturnUrl(variantId) {
        if (!detailLoginLink || !detailLoginLink.getAttribute('data-detail-return-url')) return;
        try {
            var returnTarget = new URL(detailLoginLink.getAttribute('data-detail-return-url'), window.location.href);
            var loginTarget = new URL(detailLoginLink.href, window.location.href);
            if (returnTarget.origin !== window.location.origin || loginTarget.origin !== window.location.origin) return;

            if (variantId) returnTarget.searchParams.set('maBienThe', variantId);
            else returnTarget.searchParams.delete('maBienThe');
            var branchId = detailBranch ? detailBranch.value : '';
            if (branchId) returnTarget.searchParams.set('maChiNhanh', branchId);
            else returnTarget.searchParams.delete('maChiNhanh');

            loginTarget.searchParams.set('returnUrl', returnTarget.pathname + returnTarget.search + returnTarget.hash);
            detailLoginLink.href = loginTarget.pathname + loginTarget.search + loginTarget.hash;
        } catch (error) {
            // Keep the server-rendered internal login URL if URL parsing is unavailable.
        }
    }
    function updateVehicleImage(imageUrl, colorName, variantId) {
        if (branchFormVariant && variantId) branchFormVariant.value = variantId;
        thumbnails.forEach(function (thumbnail) {
            thumbnail.setAttribute('aria-pressed', String(thumbnail.getAttribute('data-ma-bien-the') === variantId));
        });
        if (mainVehicleImage && imageUrl) {
            mainVehicleImage.src = imageUrl;
            mainVehicleImage.alt = mainVehicleImage.getAttribute('data-vehicle-name') + (colorName ? ' - ' + colorName : '');
        }
        updateLoginReturnUrl(variantId);
    }
    colorChoices.forEach(function (choice) {
        choice.addEventListener('change', function () {
            if (choice.checked) updateVehicleImage(choice.getAttribute('data-image-url'), choice.getAttribute('data-color-name'), choice.value);
        });
    });
    var selectedColor = Array.prototype.find.call(colorChoices, function (choice) { return choice.checked; });
    if (selectedColor) updateVehicleImage(selectedColor.getAttribute('data-image-url'), selectedColor.getAttribute('data-color-name'), selectedColor.value);
    if (detailBranch) detailBranch.addEventListener('change', function () {
        var currentColor = Array.prototype.find.call(colorChoices, function (choice) { return choice.checked; });
        updateLoginReturnUrl(currentColor ? currentColor.value : (branchFormVariant ? branchFormVariant.value : null));
    });
    thumbnails.forEach(function (thumbnail) {
        thumbnail.addEventListener('click', function () {
            var variantId = thumbnail.getAttribute('data-ma-bien-the');

            var matchingChoice = Array.prototype.find.call(colorChoices, function (choice) {
                return choice.value === variantId;
            });
            if (matchingChoice) {
                matchingChoice.checked = true;
                matchingChoice.dispatchEvent(new Event('change', { bubbles: true }));
            } else {
                updateVehicleImage(thumbnail.getAttribute('data-image-url'), '');
            }
        });
    });
    if (button && menu) {
        button.addEventListener('click', function () { var open = button.getAttribute('aria-expanded') !== 'true'; button.setAttribute('aria-expanded', String(open)); menu.classList.toggle('open', open); });
        menu.addEventListener('click', function (event) {
            var link = event.target.closest('a');
            if (!link || !window.matchMedia('(max-width: 991px)').matches) return;
            var dropdown = link.closest('.nav-dropdown');
            // Bấm vào chữ "Sản phẩm" => xổ/thu menu con, không chuyển trang
            if (dropdown && link.parentNode === dropdown) {
                event.preventDefault();
                dropdown.classList.toggle('open');
                return;
            }
            // Bấm link khác => đóng cả menu
            menu.classList.remove('open');
            button.setAttribute('aria-expanded', 'false');
        });
        document.addEventListener('keydown', function (event) { if (event.key === 'Escape') { menu.classList.remove('open'); button.setAttribute('aria-expanded', 'false'); } });
    }
    // Icon user trên mobile: bấm để mở/đóng menu Đăng nhập, bấm ra ngoài thì đóng
    var account = document.querySelector('.account-menu');
    if (account) {
        var accountLink = account.querySelector('.icon-button');
        accountLink.addEventListener('click', function (event) {
            if (!window.matchMedia('(max-width: 991px)').matches) return;
            event.preventDefault();
            account.classList.toggle('open');
        });
        document.addEventListener('click', function (event) {
            if (!account.contains(event.target)) account.classList.remove('open');
        });
    }
    var slides = document.querySelectorAll('.hero-slide'), dots = document.querySelectorAll('.slider-dots button'), current = 0;
    var nextCategory = document.querySelector('.category-next');
    if (nextCategory) nextCategory.addEventListener('click', function () {
        var grid = document.querySelector('.category-grid');
        var end = grid.scrollLeft + grid.clientWidth >= grid.scrollWidth - 5;
        grid.scrollTo({ left: end ? 0 : grid.scrollLeft + grid.clientWidth, behavior: window.matchMedia('(prefers-reduced-motion: reduce)').matches ? 'auto' : 'smooth' });
    });
    var countdown = document.querySelector('[data-sale-end]');
    if (countdown) {
        var end = Date.parse(countdown.getAttribute('data-sale-end'));
        function tick() {
            var seconds = Math.max(0, Math.floor((end - Date.now()) / 1000));
            var values = { days: Math.floor(seconds / 86400), hours: Math.floor(seconds / 3600) % 24, minutes: Math.floor(seconds / 60) % 60, seconds: seconds % 60 };
            Object.keys(values).forEach(function (unit) { countdown.querySelector('[data-unit="' + unit + '"]').textContent = String(values[unit]).padStart(2, '0'); });
        }
        if (Number.isFinite(end)) { tick(); setInterval(tick, 1000); }
    }
    function show(index) {
        current = (index + slides.length) % slides.length;
        slides.forEach(function (slide, i) { slide.classList.toggle('active', i === current); slide.setAttribute('aria-hidden', String(i !== current)); slide.tabIndex = i === current ? 0 : -1; });
        dots.forEach(function (dot, i) { dot.classList.toggle('active', i === current); dot.setAttribute('aria-pressed', String(i === current)); });
    }
    if (slides.length) {
        document.querySelector('.slider-arrow.prev').addEventListener('click', function () { show(current - 1); });
        document.querySelector('.slider-arrow.next').addEventListener('click', function () { show(current + 1); });
        dots.forEach(function (dot, i) { dot.addEventListener('click', function () { show(i); }); });
        if (!window.matchMedia('(prefers-reduced-motion: reduce)').matches) setInterval(function () { if (!document.hidden && !document.querySelector('.hero-slider:hover, .hero-slider:focus-within')) show(current + 1); }, 6500);
    }
}());
