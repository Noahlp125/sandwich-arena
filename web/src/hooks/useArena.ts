"use client";

import { useMutation, useQuery, useQueryClient } from "@tanstack/react-query";
import {
  BaseError,
  ContractFunctionRevertedError,
  InsufficientFundsError,
  UserRejectedRequestError,
  decodeFunctionResult,
  encodeFunctionData,
  isAddressEqual,
  type Address,
  type Hash,
} from "viem";
import { useConnection, usePublicClient, useReadContract, useWriteContract } from "wagmi";
import { sepolia } from "wagmi/chains";
import { ARENA, DEFENSE, DUEL_GAS, HOUSE_BOT, arenaAbi, botAbi, type Defense } from "@/lib/contracts";
import { parseDuel, shortAddress } from "@/lib/duel";

/** Una cuenta cualquiera sin código, para probar bots sin conectar la wallet. */
const GUEST: Address = "0x000000000000000000000000000000000000dEaD";

export function useTop() {
  return useReadContract({
    address: ARENA,
    abi: arenaAbi,
    functionName: "getTop",
    chainId: sepolia.id,
    query: { refetchInterval: 20_000 },
  });
}

/**
 * El nombre lo escribe un desconocido, así que no nos fiamos: se pide con poco
 * gas, se quitan los caracteres invisibles, se recorta y nadie puede hacerse
 * pasar por La Casa.
 */
export function useBotName(bot: Address): string {
  const client = usePublicClient({ chainId: sepolia.id });
  const isHouse = isAddressEqual(bot, HOUSE_BOT);

  const { data } = useQuery({
    queryKey: ["bot-name", bot],
    enabled: !isHouse && !!client,
    staleTime: Infinity,
    retry: false,
    queryFn: async () => {
      try {
        const response = await client!.call({
          to: bot,
          data: encodeFunctionData({ abi: botAbi, functionName: "name" }),
          gas: 100_000n,
        });
        if (!response.data) return null;
        const raw = decodeFunctionResult({ abi: botAbi, functionName: "name", data: response.data });
        const clean = raw.replace(/\p{C}/gu, "").replace(/\s+/g, " ").trim();
        const name = Array.from(clean).slice(0, 20).join("");
        return name.toLowerCase().replace(/[^a-z]/g, "") === "lacasa" ? null : name;
      } catch {
        return null; // name() es opcional
      }
    },
  });

  if (isHouse) return "La Casa";
  return data || shortAddress(bot);
}

export function useDuel(hash: Hash) {
  const client = usePublicClient({ chainId: sepolia.id });
  return useQuery({
    queryKey: ["duel", hash],
    enabled: !!client,
    staleTime: Infinity,
    queryFn: async () => parseDuel((await client!.getTransactionReceipt({ hash })).logs),
  });
}

/** Duelo de verdad: se firma con la wallet y queda en la cadena. */
export function useRunDuel() {
  const client = usePublicClient({ chainId: sepolia.id });
  const queryClient = useQueryClient();
  const { mutateAsync: write } = useWriteContract();

  return useMutation({
    mutationFn: async ({ bot, defense }: { bot: Address; defense: Defense }): Promise<Hash> => {
      await assertIsContract(client!, bot);
      const hash = await write({
        address: ARENA,
        abi: arenaAbi,
        functionName: "duel",
        args: [bot, DEFENSE[defense]],
        chainId: sepolia.id,
        gas: DUEL_GAS,
      });
      const receipt = await client!.waitForTransactionReceipt({ hash });
      if (receipt.status !== "success") throw new Error("La transacción ha fallado en la cadena.");
      // La wallet puede sustituir la transacción si se acelera: manda la que entró.
      return receipt.transactionHash;
    },
    onSuccess: () => queryClient.invalidateQueries({ queryKey: ["readContract"] }),
  });
}

/** Ensayo gratis: se simula en un nodo, sin wallet y sin guardar nada. */
export function useTryBot() {
  const client = usePublicClient({ chainId: sepolia.id });
  const { address } = useConnection();

  return useMutation({
    mutationFn: async (bot: Address) => {
      await assertIsContract(client!, bot);
      const { result } = await client!.simulateContract({
        address: ARENA,
        abi: arenaAbi,
        functionName: "duel",
        args: [bot, DEFENSE.slippage],
        account: address ?? GUEST,
        gas: DUEL_GAS,
      });
      return result;
    },
  });
}

async function assertIsContract(client: NonNullable<ReturnType<typeof usePublicClient>>, bot: Address) {
  if (!(await client.getCode({ address: bot }))) {
    throw new Error("En esa dirección no hay ningún contrato en Sepolia.");
  }
}

export function explainError(error: unknown): string {
  if (error instanceof BaseError) {
    if (error.walk((e) => e instanceof UserRejectedRequestError)) return "Has cancelado la firma.";
    if (error.walk((e) => e instanceof InsufficientFundsError)) return "No tienes suficiente ETH de Sepolia para el gas.";
    const revert = error.walk((e) => e instanceof ContractFunctionRevertedError);
    if (revert instanceof ContractFunctionRevertedError && revert.data?.errorName === "DirectCallOnly") {
      return "La arena no admite smart accounts. Usa una cuenta normal.";
    }
    return error.shortMessage;
  }
  return error instanceof Error ? error.message : "Algo ha fallado. Inténtalo otra vez.";
}