import { type ReactNode, useRef } from 'react';

interface FileButtonProps {
  accept: string;
  disabled?: boolean;
  quiet?: boolean;
  onPick: (file: File) => void;
  children: ReactNode;
}

/** Button that opens the file picker. The same file can be chosen twice in a row. */
export default function FileButton({ accept, disabled, quiet = false, onPick, children }: FileButtonProps) {
  const input = useRef<HTMLInputElement>(null);
  return (
    <>
      <button
        type="button"
        className={quiet ? 'adm-button adm-button-quiet' : 'adm-button'}
        disabled={disabled}
        onClick={() => input.current?.click()}
      >
        {children}
      </button>
      <input
        ref={input}
        type="file"
        hidden
        accept={accept}
        onChange={(event) => {
          const file = event.target.files?.[0];
          event.target.value = '';
          if (file) onPick(file);
        }}
      />
    </>
  );
}
