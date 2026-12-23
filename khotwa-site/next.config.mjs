export default {
  poweredByHeader: false,
  experimental: {cpus: 2},
  async rewrites() {
    return [{ source: '/workspace/:path*', destination: '/dashboard.html' }];
  },
  async headers() {
    return [{source:'/:path*',headers:[
      {key:'X-Content-Type-Options',value:'nosniff'},
      {key:'Referrer-Policy',value:'same-origin'},
      {key:'X-Frame-Options',value:'DENY'},
    ]}];
  }
};
