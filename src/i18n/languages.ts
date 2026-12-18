
import type { ComponentType, SVGProps } from "react";

import UsFlagIcon from "@/icons/flag-us.svg?react";
import { FlagIcon as GenericFlagIcon } from "@/icons";

import { type Locale, isRtl, routing } from "./routing";

export interface Language {
  id: Locale;
  name: string;
  shortName: string;
  FlagIcon: ComponentType<SVGProps<SVGSVGElement>>;
  badge?: string;
}

export const languages: readonly Language[] = [
  {
    id: "ar",
    name: "العربية",
    shortName: "AR",
    FlagIcon: GenericFlagIcon,
  },
  {
    id: "en",
    name: "English",
    shortName: "EN",
    FlagIcon: UsFlagIcon,
  },
];

const defaultLanguage =
  languages.find((language) => language.id === routing.defaultLocale) ??
  languages[0];

export const getLanguage = (locale: Locale): Language =>
  languages.find((language) => language.id === locale) ?? defaultLanguage;

export { isRtl };
