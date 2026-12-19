






-- =============================================
-- Author:		<Author,,Name>
-- Create date: <Create Date,,>
-- Description:	<Description,,>
-- =============================================
Create PROCEDURE [dbo].[BE_Employee_ActivateDeactivate]
@employeeId bigint,
@isActive bit
AS
BEGIN

	SET NOCOUNT ON;
	UPDATE employees SET employees.isActive = @isActive where employeeId = @employeeId  
END

GO

