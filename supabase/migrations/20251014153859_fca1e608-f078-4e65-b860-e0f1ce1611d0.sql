-- Function to safely get user_id by email
CREATE OR REPLACE FUNCTION public.get_user_id_by_email(user_email text)
RETURNS uuid
LANGUAGE sql
SECURITY DEFINER
SET search_path = public
AS $$
  SELECT id FROM auth.users WHERE email = user_email LIMIT 1;
$$;

-- Update shared_expenses RLS policies to allow viewing expenses as participant
DROP POLICY IF EXISTS "Allow users to manage their own expenses" ON shared_expenses;

CREATE POLICY "Users can create expenses"
ON shared_expenses
FOR INSERT
WITH CHECK (created_by = auth.uid());

CREATE POLICY "Users can view their created expenses"
ON shared_expenses
FOR SELECT
USING (created_by = auth.uid());

CREATE POLICY "Users can view expenses they participate in"
ON shared_expenses
FOR SELECT
USING (
  EXISTS (
    SELECT 1 FROM expense_participants
    WHERE expense_participants.expense_id = shared_expenses.id
    AND expense_participants.user_id = auth.uid()
  )
);

CREATE POLICY "Creators can update their expenses"
ON shared_expenses
FOR UPDATE
USING (created_by = auth.uid());

CREATE POLICY "Creators can delete their expenses"
ON shared_expenses
FOR DELETE
USING (created_by = auth.uid());

-- Update expense_participants RLS to allow creators to add participants
DROP POLICY IF EXISTS "Allow users to manage their own participants" ON expense_participants;

CREATE POLICY "Users can view their own participation"
ON expense_participants
FOR SELECT
USING (user_id = auth.uid());

CREATE POLICY "Expense creators can add participants"
ON expense_participants
FOR INSERT
WITH CHECK (
  EXISTS (
    SELECT 1 FROM shared_expenses
    WHERE shared_expenses.id = expense_participants.expense_id
    AND shared_expenses.created_by = auth.uid()
  )
);

CREATE POLICY "Users can update their own participation"
ON expense_participants
FOR UPDATE
USING (user_id = auth.uid());