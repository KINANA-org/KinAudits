






-- =============================================
-- Author:		<Author,,Name>
-- Create date: <Create Date,,>
-- Description:	<Description,,>
-- =============================================
Create PROCEDURE [dbo].[BE_Schedule_ActivateDeactivate]
@scheduleId bigint,
@isActive bit
AS
BEGIN

	SET NOCOUNT ON;
	UPDATE schedules SET schedules.isActive = @isActive where scheduleId = @scheduleId 
END

GO

