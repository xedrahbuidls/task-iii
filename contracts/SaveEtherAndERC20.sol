// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

interface IERC20 {
    function transferFrom(address from, address to, uint256 amount) external returns (bool);
    function transfer(address to, uint256 amount) external returns (bool);
    function balanceOf(address account) external view returns (uint256);
}

contract SaveEtherAndERC20 {
    mapping(address => uint256) public etherBalances;
    mapping(address => mapping(address => uint256)) public tokenBalances;
    mapping(address => address[]) private userTokens;
    mapping(address => mapping(address => bool)) private hasDepositedToken;

    event EtherDepositSuccessful(address indexed sender, uint256 amount);
    event EtherWithdrawalSuccessful(address indexed receiver, uint256 amount);
    event TokenDepositSuccessful(address indexed sender, address indexed token, uint256 amount);
    event TokenWithdrawalSuccessful(address indexed receiver, address indexed token, uint256 amount);

    function depositEther() external payable {
        require(msg.value > 0, "Can't deposit zero value");
        etherBalances[msg.sender] += msg.value;
        emit EtherDepositSuccessful(msg.sender, msg.value);
    }

    function withdrawEther(uint256 _amount) external {
        uint256 userBalance = etherBalances[msg.sender];
        require(userBalance >= _amount, "Insufficient ether balance");
        require(_amount > 0, "Can't withdraw zero");
        
        etherBalances[msg.sender] = userBalance - _amount;
        
        (bool success, ) = payable(msg.sender).call{value: _amount}("");
        require(success, "Ether transfer failed");
        
        emit EtherWithdrawalSuccessful(msg.sender, _amount);
    }

    function getEtherBalance() external view returns (uint256) {
        return etherBalances[msg.sender];
    }

    function depositToken(address _token, uint256 _amount) external {
        require(_token != address(0), "Invalid token address");
        require(_amount > 0, "Can't deposit zero amount");
        
        if (!hasDepositedToken[msg.sender][_token]) {
            userTokens[msg.sender].push(_token);
            hasDepositedToken[msg.sender][_token] = true;
        }
        
        bool success = IERC20(_token).transferFrom(msg.sender, address(this), _amount);
        require(success, "Token transfer failed");
        
        tokenBalances[msg.sender][_token] += _amount;
        
        emit TokenDepositSuccessful(msg.sender, _token, _amount);
    }

    function withdrawToken(address _token, uint256 _amount) external {
        require(_token != address(0), "Invalid token address");
        require(_amount > 0, "Can't withdraw zero");
        
        uint256 userBalance = tokenBalances[msg.sender][_token];
        require(userBalance >= _amount, "Insufficient token balance");
        
        tokenBalances[msg.sender][_token] = userBalance - _amount;
        
        bool success = IERC20(_token).transfer(msg.sender, _amount);
        require(success, "Token transfer failed");
        
        emit TokenWithdrawalSuccessful(msg.sender, _token, _amount);
    }

    function getTokenBalance(address _token) external view returns (uint256) {
        return tokenBalances[msg.sender][_token];
    }

    function getContractEtherBalance() external view returns (uint256) {
        return address(this).balance;
    }

    function getContractTokenBalance(address _token) external view returns (uint256) {
        return IERC20(_token).balanceOf(address(this));
    }

    function getUserDepositedTokens(address _user) external view returns (address[] memory) {
        return userTokens[_user];
    }

    receive() external payable {
        etherBalances[msg.sender] += msg.value;
        emit EtherDepositSuccessful(msg.sender, msg.value);
    }

    fallback() external payable {}
}