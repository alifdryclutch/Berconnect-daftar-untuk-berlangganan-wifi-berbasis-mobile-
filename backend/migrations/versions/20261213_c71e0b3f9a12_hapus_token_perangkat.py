"""hapus token_perangkat (FCM/Firebase tidak dipakai)

Revision ID: c71e0b3f9a12
Revises: a63cd603e4cc
Create Date: 2026-12-13
"""
from collections.abc import Sequence

import sqlalchemy as sa
from alembic import op


revision: str = 'c71e0b3f9a12'
down_revision: str | None = 'a63cd603e4cc'
branch_labels: str | Sequence[str] | None = None
depends_on: str | Sequence[str] | None = None


def upgrade() -> None:
    op.drop_index(op.f('ix_token_perangkat_user_id'), table_name='token_perangkat', if_exists=True)
    op.drop_table('token_perangkat', if_exists=True)


def downgrade() -> None:
    op.create_table('token_perangkat',
    sa.Column('token', sa.String(length=500), nullable=False),
    sa.Column('user_id', sa.Integer(), nullable=False),
    sa.Column('created_at', sa.DateTime(timezone=True), server_default=sa.text('now()'), nullable=False),
    sa.ForeignKeyConstraint(['user_id'], ['users.id'], ondelete='CASCADE'),
    sa.PrimaryKeyConstraint('token')
    )
    op.create_index(op.f('ix_token_perangkat_user_id'), 'token_perangkat', ['user_id'], unique=False)
