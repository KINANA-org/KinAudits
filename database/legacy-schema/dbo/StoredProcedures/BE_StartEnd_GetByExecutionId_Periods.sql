



-- =============================================
-- Author:		<Author,,Name>
-- Create date: <Create Date,,>
-- Description:	<Description,,>
-- =============================================
CREATE PROCEDURE [dbo].[BE_StartEnd_GetByExecutionId_Periods]

@ExecutionId bigInt
AS
BEGIN
	-- SET NOCOUNT ON added to prevent extra result sets from
	-- interfering with SELECT statements.
	SET NOCOUNT ON;

	SELECT P1.fromDate,P2.toDate from executions as E
	Inner JOIN periods as P1
	On P1.periodId = E.fromPeriodId
	Inner JOIN periods as P2
	On P2.periodId = E.toPeriodId
   
   WHERE E.executionId = @ExecutionId
END

GO

