-- =============================================
-- Author:		<Author,,Name>
-- Create date: <Create Date,,>
-- Description:	<Description,,>
-- =============================================
CREATE PROCEDURE [dbo].[MOB_Login_GetEmployeeDataByUserId]
	-- Add the parameters for the stored procedure here
		@userId nvarchar(128)
    
AS
BEGIN
	-- SET NOCOUNT ON added to prevent extra result sets from
	-- interfering with SELECT statements.
	SET NOCOUNT ON;

    -- Insert statements for procedure here
SELECT employeeId,employeeName
FROM            employees 
where employees.userSecId=@userId

END

GO

