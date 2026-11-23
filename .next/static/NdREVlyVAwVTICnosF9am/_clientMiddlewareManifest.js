self.__MIDDLEWARE_MATCHERS = [
  {
    "regexp": "^(?:\\/(_next\\/data\\/[^/]{1,}))?(?:\\/((?!_next\\/static|_next\\/image|favicon.ico|apple-icon.png|icon.png|opengraph-image.png|robots.txt|sitemap.xml|manifest.webmanifest|sw.js|icons\\/).*))(\\.json|\\.rsc|\\.segments\\/.+\\.segment\\.rsc)?[\\/#\\?]?$",
    "originalSource": "/((?!_next/static|_next/image|favicon.ico|apple-icon.png|icon.png|opengraph-image.png|robots.txt|sitemap.xml|manifest.webmanifest|sw.js|icons/).*)"
  }
];self.__MIDDLEWARE_MATCHERS_CB && self.__MIDDLEWARE_MATCHERS_CB()