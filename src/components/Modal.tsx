import type { ReactNode } from 'react';

type Props = {
  id: string;
  open: boolean;
  title: string;
  onClose: () => void;
  children: ReactNode;
};

export function Modal({ id, open, title, onClose, children }: Props) {
  return (
    <div
      className={'modal-overlay' + (open ? ' open' : '')}
      id={id}
      role="presentation"
      onMouseDown={(e) => {
        if (e.target === e.currentTarget) onClose();
      }}
    >
      <div className="modal" onMouseDown={(e) => e.stopPropagation()}>
        <div className="modal-handle" />
        <div className="modal-title">{title}</div>
        {children}
      </div>
    </div>
  );
}
