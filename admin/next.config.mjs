/** @type {import('next').NextConfig} */
const nextConfig = {
  reactStrictMode: true,
  images: {
    unoptimized: true,
    remotePatterns: [
      { protocol: 'https', hostname: 'ci.encar.com' },
      { protocol: 'http', hostname: 'localhost' }
    ]
  }
};

export default nextConfig;
