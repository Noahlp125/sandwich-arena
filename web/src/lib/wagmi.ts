import { createConfig, http } from "wagmi";
import { sepolia } from "wagmi/chains";

/** Detecta sola las wallets del navegador (Rabby, MetaMask…). */
export const config = createConfig({
  chains: [sepolia],
  ssr: true,
  transports: {
    [sepolia.id]: http("https://ethereum-sepolia-rpc.publicnode.com"),
  },
});

declare module "wagmi" {
  interface Register {
    config: typeof config;
  }
}