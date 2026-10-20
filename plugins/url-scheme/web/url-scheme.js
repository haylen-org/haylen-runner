// Web part of the URL Scheme plugin. A page is the link that opened it, so the hash of the page address stands in for the links of the scheme: it holds a link without its scheme, such as "#open/url/https%3A%2F%2Fexample.com%2Fapp.zip", when the page loads and at every later change of the hash, which reaches the app as a link of the scheme of the plugin.
export default class UrlSchemePlugin {
    start(context) {
        this.context = context;
        window.addEventListener("hashchange", () => this.openHash());
        this.openHash();
    }

    openHash() {
        if (location.hash.length > 1) {
            this.context.openLink(`${this.context.parameters.scheme}://${location.hash.slice(1)}`);
        }
    }
}
