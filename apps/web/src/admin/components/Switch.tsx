interface SwitchProps {
  label: string;
  checked: boolean;
  disabled?: boolean;
  onChange: (checked: boolean) => void;
}

/** On and off control. It shows the saved state: it does not move until the change is accepted. */
export default function Switch({ label, checked, disabled = false, onChange }: SwitchProps) {
  return (
    <button
      type="button"
      role="switch"
      className="adm-switch"
      aria-checked={checked}
      aria-label={label}
      aria-busy={disabled}
      onClick={() => {
        if (!disabled) onChange(!checked);
      }}
    >
      <i aria-hidden="true" />
    </button>
  );
}
