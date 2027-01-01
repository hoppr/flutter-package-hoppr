// Sample cards of HopprTestAd.MASTHEAD, read by the masthead page. Inline images only: works offline.
window.hopprTestAd = (function () {
    'use strict';
    function svg(width, height, body) {
        return 'data:image/svg+xml,' + encodeURIComponent('<svg xmlns="http://www.w3.org/2000/svg" width="' + width
            + '" height="' + height + '" viewBox="0 0 ' + width + ' ' + height + '">' + body + '</svg>');
    }
    function banner(from, to, title) {
        return svg(1920, 480, '<defs><linearGradient id="g"><stop stop-color="' + from + '"/><stop offset="1" stop-color="'
            + to + '"/></linearGradient></defs><rect width="1920" height="480" fill="url(#g)"/>'
            + '<text x="640" y="235" fill="#fff" font-family="sans-serif" font-size="84" font-weight="700" text-anchor="middle">'
            + title + '</text><text x="640" y="310" fill="#fff" font-family="sans-serif" font-size="40" text-anchor="middle">'
            + 'Hoppr test ad, 1920 x 480</text>');
    }
    // A real QR code, its text is "Hoppr test ad".
    var qr = svg(1920, 1080, '<rect width="1920" height="1080" fill="#fff"/><g transform="translate(550 110) scale(39)">'
        + '<path d="M0 0h7v1h-7zM8 0h2v1h-2zM14 0h7v1h-7zM0 1h1v1h-1zM6 1h1v1h-1zM9 1h1v1h-1zM14 1h1v1h-1zM20 1h1v1h-1zM0 2h1v1h-1zM2 2h3v1h-3zM6 2h1v1h-1zM8 2h1v1h-1zM11 2h1v1h-1zM14 2h1v1h-1zM16 2h3v1h-3zM20 2h1v1h-1zM0 3h1v1h-1zM2 3h3v1h-3zM6 3h1v1h-1zM8 3h2v1h-2zM11 3h2v1h-2zM14 3h1v1h-1zM16 3h3v1h-3zM20 3h1v1h-1zM0 4h1v1h-1zM2 4h3v1h-3zM6 4h1v1h-1zM9 4h4v1h-4zM14 4h1v1h-1zM16 4h3v1h-3zM20 4h1v1h-1zM0 5h1v1h-1zM6 5h1v1h-1zM8 5h1v1h-1zM11 5h2v1h-2zM14 5h1v1h-1zM20 5h1v1h-1zM0 6h7v1h-7zM8 6h1v1h-1zM10 6h1v1h-1zM12 6h1v1h-1zM14 6h7v1h-7zM8 7h1v1h-1zM10 7h1v1h-1zM12 7h1v1h-1zM0 8h2v1h-2zM3 8h1v1h-1zM6 8h2v1h-2zM10 8h1v1h-1zM12 8h4v1h-4zM17 8h2v1h-2zM20 8h1v1h-1zM0 9h2v1h-2zM3 9h2v1h-2zM7 9h4v1h-4zM13 9h3v1h-3zM18 9h1v1h-1zM2 10h1v1h-1zM6 10h1v1h-1zM11 10h1v1h-1zM16 10h2v1h-2zM19 10h1v1h-1zM2 11h1v1h-1zM4 11h2v1h-2zM7 11h2v1h-2zM10 11h1v1h-1zM12 11h5v1h-5zM18 11h2v1h-2zM0 12h1v1h-1zM3 12h1v1h-1zM5 12h5v1h-5zM12 12h2v1h-2zM15 12h1v1h-1zM17 12h2v1h-2zM9 13h2v1h-2zM12 13h1v1h-1zM15 13h2v1h-2zM20 13h1v1h-1zM0 14h7v1h-7zM8 14h1v1h-1zM10 14h1v1h-1zM12 14h3v1h-3zM19 14h2v1h-2zM0 15h1v1h-1zM6 15h1v1h-1zM9 15h2v1h-2zM13 15h3v1h-3zM18 15h1v1h-1zM0 16h1v1h-1zM2 16h3v1h-3zM6 16h1v1h-1zM9 16h1v1h-1zM11 16h1v1h-1zM13 16h2v1h-2zM19 16h2v1h-2zM0 17h1v1h-1zM2 17h3v1h-3zM6 17h1v1h-1zM8 17h2v1h-2zM11 17h3v1h-3zM15 17h1v1h-1zM20 17h1v1h-1zM0 18h1v1h-1zM2 18h3v1h-3zM6 18h1v1h-1zM10 18h1v1h-1zM15 18h2v1h-2zM18 18h1v1h-1zM20 18h1v1h-1zM0 19h1v1h-1zM6 19h1v1h-1zM8 19h1v1h-1zM10 19h2v1h-2zM15 19h3v1h-3zM0 20h7v1h-7zM8 20h3v1h-3zM12 20h2v1h-2zM19 20h1v1h-1z"/></g><text x="960" y="1030" font-family="sans-serif" font-size="48" text-anchor="middle">Hoppr test ad</text>');
    return {
        label: 'Test ad',
        ad: { banners: [banner('#5b2be0', '#e0407b', 'Card 1: QR code')], qrUrl: qr, destination: null,
              clickTrackers: [], impTrackers: [] },
        fillers: [
            { imageUrl: banner('#444', '#888', 'Filler') , destination: null },
            { imageUrl: banner('#0b6e4f', '#08a4bd', 'Card 2: link'), destination: 'hoppr-test://click' },
            { imageUrl: banner('#8a3ffc', '#0f62fe', 'Card 3: buttons'), destination: null, buttons: [
                { text: 'Watch now', destination: 'hoppr-test://watch' },
                { text: 'Details', destination: 'hoppr-test://details' },
                { text: 'Add to my list', destination: 'hoppr-test://add-to-list' }
            ] }
        ]
    };
})();
